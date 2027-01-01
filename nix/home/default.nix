{
  pkgs,
  lib,
  username,
  homeDirectory,
  ...
}:
{
  imports = [
    ./shell.nix
    ./git.nix
    ./tmux.nix
    ./editor.nix
    ./scripts.nix
    ./agents.nix
  ];

  home.username = lib.mkDefault username;
  home.homeDirectory = lib.mkDefault homeDirectory;
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  home.packages = import ../packages.nix { inherit pkgs; };
}
