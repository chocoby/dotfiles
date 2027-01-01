{
  description = "CLI packages for chocoby/dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (
        pkgs:
        let
          dotfiles-packages = pkgs.buildEnv {
            name = "dotfiles-packages";
            paths = import ./nix/packages.nix { inherit pkgs; };
          };
        in
        {
          inherit dotfiles-packages;
          default = dotfiles-packages;
        }
      );

      checks = forAllSystems (pkgs: {
        packages = self.packages.${pkgs.stdenv.hostPlatform.system}.dotfiles-packages;
      });
    };
}
