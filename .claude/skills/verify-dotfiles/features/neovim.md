# Neovim

`nvim`, installed via Nix (`~/.nix-profile/bin/nvim`), and the `vim` alias start Neovim with `~/.config/nvim/init.lua`. That config bootstraps lazy.nvim and the plugins, which an install script syncs headless.

## Sub-features

- `nvim-binary` means `nvim` resolves into `/nix/store/.../bin/nvim`, and `vim` is an alias for it.
- `nvim-plugins` means lazy.nvim and the configured plugins are installed under `~/.local/share/nvim/lazy`.
- `nvim-start` means Neovim starts headless with no errors, and the colorscheme is `jellybeans-nvim`.
- `nvim-ui` means the interactive UI opens and quits cleanly in a terminal.

## How to get to it (user POV)

- Run `nvim <file>` or `vim <file>` from the login shell.
- Run `git commit` without `-m`, which opens `$EDITOR`.

## Driving it with verify.sh

Preconditions:

- The container is ready, and `$V doctor <run-id>` passes.

- **Binary.** Run `$V save <run-id> nvim-binary 'readlink -f "$(command -v nvim)"; alias vim; nvim --version | head -1'`. The path starts with `/nix/store/` and ends in `/bin/nvim`, the alias line is `vim=nvim`, and a version prints.
- **Plugins and colorscheme.** Run `$V save <run-id> nvim-start 'ls ~/.local/share/nvim/lazy; nvim --headless "+lua io.write(vim.g.colors_name or \"none\")" +qa 2>&1'`. `lazy.nvim` is listed, and the output ends with `jellybeans-nvim` and no `Error`.
- **UI.** Run `$V tui-start <run-id>`, then `$V keys <run-id> 'nvim /tmp/x.txt' Enter`, wait, then `$V capture <run-id> nvim-ui`. The status line shows `/tmp/x.txt`, with `~` filler lines above it. Quit with `$V keys <run-id> Escape ':q!' Enter`, and capture again to see the zsh prompt return.

## Gotchas

- Plugin sync needs the network at install time. A failed `Lazy! update` shows in `install.log` under `install-neovim-plugins`.
- Mason LSP servers are installed only by `mise run update:nvim`, not by `install.sh`. A missing LSP in the container is expected.
- The first interactive start compiles Tree-sitter parsers, and the message line reads `[nvim-treesitter/install/...]: Compiling parser`. Capture again before you call it hung.
