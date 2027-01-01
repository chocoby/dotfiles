{
  description = "Dotfiles and packages for chocoby/dotfiles managed with Nix Flakes, Home Manager, and nix-darwin";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tmux-loadavg = {
      url = "github:chocoby/tmux-loadavg";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      ...
    }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Resolve the invoking user when evaluated with --impure (e.g. install.sh on any machine/VM).
      # In pure evaluation (nix flake check / show), builtins.getEnv returns "" and falls back safely.
      impureUser =
        let
          sudoUser = builtins.getEnv "SUDO_USER";
          user = builtins.getEnv "USER";
        in
        if sudoUser != "" then
          sudoUser
        else if user != "" then
          user
        else
          "user";

      impureLinuxHome =
        let
          home = builtins.getEnv "HOME";
        in
        if home != "" then home else "/home/${impureUser}";

      impureDarwinHome = "/Users/${impureUser}";

      mkHome =
        {
          system,
          username,
          homeDirectory,
        }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = {
            inherit inputs username homeDirectory;
          };
          modules = [ ./nix/home ];
        };

      mkDarwin =
        {
          username,
          homeDirectory,
        }:
        nix-darwin.lib.darwinSystem {
          specialArgs = {
            inherit inputs username homeDirectory;
          };
          modules = [ ./nix/darwin ];
        };
    in
    {
      packages = forAllSystems (
        pkgs:
        let
          system = pkgs.stdenv.hostPlatform.system;
          dotfiles-packages = pkgs.buildEnv {
            name = "dotfiles-packages";
            paths = import ./nix/packages.nix { inherit pkgs; };
          };
        in
        {
          inherit dotfiles-packages;
          default = dotfiles-packages;
          home-manager = home-manager.packages.${system}.home-manager;
        }
        // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
          darwin-rebuild = nix-darwin.packages.${system}.darwin-rebuild;
        }
      );

      homeConfigurations = {
        # Pure named targets for disposable Ubuntu containers and flake checks.
        ubuntu = mkHome {
          system = "x86_64-linux";
          username = "ubuntu";
          homeDirectory = "/home/ubuntu";
        };
        "ubuntu-arm64" = mkHome {
          system = "aarch64-linux";
          username = "ubuntu";
          homeDirectory = "/home/ubuntu";
        };

        # Dynamic targets for any username/home (used with --impure via install.sh / mise tasks).
        "default-x86_64-linux" = mkHome {
          system = "x86_64-linux";
          username = impureUser;
          homeDirectory = impureLinuxHome;
        };
        "default-aarch64-linux" = mkHome {
          system = "aarch64-linux";
          username = impureUser;
          homeDirectory = impureLinuxHome;
        };
        "default-aarch64-darwin" = mkHome {
          system = "aarch64-darwin";
          username = impureUser;
          homeDirectory = impureDarwinHome;
        };
      };

      darwinConfigurations = {
        # Pure target for GitHub Actions macOS runner and flake checks.
        runner = mkDarwin {
          username = "runner";
          homeDirectory = "/Users/runner";
        };

        # Dynamic target for any Apple Silicon Mac (used with --impure via install.sh / mise tasks).
        default = mkDarwin {
          username = impureUser;
          homeDirectory = impureDarwinHome;
        };
      };

      checks = {
        x86_64-linux = {
          packages = self.packages.x86_64-linux.dotfiles-packages;
          home-activation = self.homeConfigurations.ubuntu.activationPackage;
        };
        aarch64-linux = {
          packages = self.packages.aarch64-linux.dotfiles-packages;
          home-activation = self.homeConfigurations."ubuntu-arm64".activationPackage;
        };
        aarch64-darwin = {
          packages = self.packages.aarch64-darwin.dotfiles-packages;
          darwin-system = self.darwinConfigurations.runner.system;
        };
      };
    };
}
