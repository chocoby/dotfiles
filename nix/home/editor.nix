{ pkgs, lib, ... }:
let
  nvimInit = ../../config/nvim/init.lua;
  nvimInitHash = builtins.hashFile "sha256" nvimInit;
in
{
  home.file = {
    ".config/nvim/init.lua".source = nvimInit;
    ".vimrc".source = ../../config/vimrc;
    ".config/Code/User/settings.json".source = ../../config/Code/User/settings.json;
    ".config/ghostty/config".source = ../../config/ghostty/config;
    ".config/rex/init.lua".source = ../../config/rex/init.lua;
    ".hammerspoon/init.lua".source = ../../config/hammerspoon/init.lua;
    ".bundle/config".source = ../../config/bundle/config;
    ".gemrc".source = ../../config/gemrc;
    ".my.cnf".source = ../../config/my.cnf;
    ".pryrc".source = ../../config/pryrc;
    ".config/go/telemetry/mode".source = ../../config/go/telemetry/mode;
  };

  home.activation.syncNeovimPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ "''${DOTFILES_SKIP_NVIM_SYNC:-0}" != "1" ]; then
      state_dir="$HOME/.local/state/dotfiles"
      hash_file="$state_dir/nvim-init.sha256"
      expected="${nvimInitHash}"
      if [ ! -d "$HOME/.local/share/nvim/lazy/lazy.nvim" ] || [ ! -f "$hash_file" ] || [ "$(cat "$hash_file")" != "$expected" ]; then
        PATH="${pkgs.neovim}/bin:${pkgs.git}/bin:${pkgs.tree-sitter}/bin:$PATH:/usr/bin:/bin"
        export PATH
        ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
          export LOCALE_ARCHIVE="${pkgs.glibcLocales}/lib/locale/locale-archive"
        ''}
        run "${pkgs.neovim}/bin/nvim" --headless "+Lazy! update" +qa
        if [ -z "''${DRY_RUN:-}" ]; then
          mkdir -p "$state_dir"
          printf '%s\n' "$expected" > "$hash_file"
        fi
      fi
    fi
  '';
}
