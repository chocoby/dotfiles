{ pkgs, lib, ... }:
{
  home.file = {
    ".zprofile".text = ''
      ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
        # Homebrew
        eval "$(/opt/homebrew/bin/brew shellenv)"

      ''}# Nix
      export USER="''${USER:-$(id -un)}"
      if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      elif [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
        . "$HOME/.nix-profile/etc/profile.d/nix.sh"
      fi

      # Home Manager session variables
      if [ -e "/etc/profiles/per-user/$USER/etc/profile.d/hm-session-vars.sh" ]; then
        . "/etc/profiles/per-user/$USER/etc/profile.d/hm-session-vars.sh"
      elif [ -e "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]; then
        . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
      elif [ -e "$HOME/.local/state/nix/profiles/home-manager/home-path/etc/profile.d/hm-session-vars.sh" ]; then
        . "$HOME/.local/state/nix/profiles/home-manager/home-path/etc/profile.d/hm-session-vars.sh"
      fi

      ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
        if [ -e "$HOME/.nix-profile/lib/locale/locale-archive" ]; then
          export LOCALE_ARCHIVE="$HOME/.nix-profile/lib/locale/locale-archive"
        fi

      ''}# PATH (mise shims > local > Home Manager / Nix > Homebrew > system)
      typeset -U path PATH
      path=(
        "$HOME/local/bin"
        "$HOME/.local/bin"
        "/etc/profiles/per-user/$USER/bin"
        "$HOME/.nix-profile/bin"
        /run/current-system/sw/bin
        /nix/var/nix/profiles/default/bin
        $path
      )

      # mise
      eval "$(mise activate zsh)"
    '';

    ".zshrc".source = ../../config/zsh/zshrc;
    ".zsh/fzf-sources" = {
      source = ../../config/zsh/fzf-sources;
      recursive = true;
    };
    ".zsh/git-scripts" = {
      source = ../../config/zsh/git-scripts;
      recursive = true;
    };
    ".config/starship.toml".source = ../../config/starship.toml;
    ".config/mise/config.toml".source = ../../config/mise/config.toml;
  };
}
