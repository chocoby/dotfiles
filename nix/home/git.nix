{ pkgs, lib, ... }:
{
  home.file = {
    ".config/git/config".text = ''
      [user]
          name = Kenta Okamoto
          email = 85665+chocoby@users.noreply.github.com
          signingkey = ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKf0waRVqnOwwhELvkAvnOIL68SBz5NG8vM+u5olOFL0

      [gpg]
          format = ssh

      [gpg "ssh"]
          allowedSignersFile = ~/.config/git/allowed_signers
      ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''    program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign"
      ''}
      [commit]
          gpgsign = true

      [color]
          ui = auto

      [pager]
          show = diff-highlight | less
          diff = diff-highlight | less
          log = diff-highlight | less

      [interactive]
          diffFilter = diff-highlight

      [ghq]
          root = ~/src

      [include]
          path = ~/.gitconfig_local

      [pull]
          rebase = false

      [init]
          defaultBranch = main
    '';

    ".config/git/allowed_signers".source = ../../config/git/allowed_signers;
    ".config/git/ignore".source = ../../config/git/ignore;
  };
}
