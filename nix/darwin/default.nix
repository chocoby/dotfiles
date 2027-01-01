{
  inputs,
  username,
  homeDirectory,
  ...
}:
{
  imports = [
    inputs.home-manager.darwinModules.home-manager
  ];

  nixpkgs.hostPlatform = "aarch64-darwin";

  # Let NixOS/nix-installer (or Determinate Nix) manage nix-daemon and /etc/nix/nix.conf.
  nix.enable = false;

  system.stateVersion = 7;
  system.primaryUser = username;

  users.users.${username} = {
    name = username;
    home = homeDirectory;
  };

  programs.zsh.enable = true;

  homebrew = {
    enable = true;
    brews = [
      "libyaml"
      "mole"
    ];
    casks = [
      "dominion525/tap/cmd-eikana"
      "ghostty"
      "rectangle"
    ];
    onActivation = {
      autoUpdate = false;
      cleanup = "none";
    };
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    extraSpecialArgs = {
      inherit inputs username homeDirectory;
    };
    users.${username} = import ../home;
  };
}
