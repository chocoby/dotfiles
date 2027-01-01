{ pkgs }:
let
  diff-highlight = pkgs.runCommand "diff-highlight" { } ''
    mkdir -p "$out/bin"
    ln -s "${pkgs.git}/share/git/contrib/diff-highlight/diff-highlight" "$out/bin/diff-highlight"
  '';
in
[
  diff-highlight
  pkgs.fzf
  pkgs.gh
  pkgs.ghq
  pkgs.git
  pkgs.gnupg
  pkgs.google-cloud-sdk
  pkgs.htop
  pkgs.jq
  pkgs.mise
  pkgs.neovim
  pkgs.ripgrep
  pkgs.starship
  pkgs.tmux
  pkgs.tree-sitter
  pkgs.zsh
]
++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
  pkgs.glibcLocales
  pkgs.unzip
  pkgs.wget
]
