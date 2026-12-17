# Zsh shell

A user's terminal opens a login zsh. `~/.zprofile` puts `~/local/bin` and `~/.local/bin` first on PATH and activates mise. `~/.zshrc` sets the environment, aliases, fzf helpers, history, and the starship prompt.

## Sub-features

- `zsh-path` means the mise shims, `~/local/bin`, and `~/.local/bin` lead PATH, in that order.
- `zsh-env` means `EDITOR=nvim` and `LESS=-R`.
- `zsh-alias` means git, tmux, and ls aliases are defined, for example `gst`, `vim`, and `ll`.
- `zsh-prompt` means the starship prompt renders in an interactive terminal.
- `zsh-fzf` means the fzf helper functions from `~/.zsh/fzf-sources` are loaded, for example `fzf_git_checkout_branch`.

## How to get to it (user POV)

- Open a terminal, which starts a login zsh.
- Run `zsh -l` from any shell.

## Driving it with verify.sh

Preconditions:

- The container is ready, and `$V doctor <run-id>` passes.

- **PATH and env.** Run `$V save <run-id> zsh-env 'print -l ${(s.:.)PATH} | head -3; echo EDITOR=$EDITOR LESS=$LESS'`. The first three entries are `/home/ubuntu/.local/share/mise/shims`, `/home/ubuntu/local/bin`, and `/home/ubuntu/.local/bin`, and the env line reads `EDITOR=nvim LESS=-R`.
- **Aliases.** Run `$V save <run-id> zsh-alias 'alias gst vim ll; whence -w fzf_git_checkout_branch'`. The output shows `gst='git status'`, `vim=nvim`, `ll='ls -lh'`, and `fzf_git_checkout_branch: function`.
- **mise.** Run `$V save <run-id> zsh-mise 'mise --version && mise ls --current'`. The exit code is 0.
- **Prompt.** Run `$V tui-start <run-id>`, then `$V keys <run-id> 'cd /tmp' Enter`, then `$V capture <run-id> zsh-prompt`. The pane shows the starship prompt: a directory line (`/tmp` after the `cd`) followed by a `❯` input line, not a bare `%` or `$`. Wait until `/tmp` appears, and capture again if it has not.

## Gotchas

- `$V sh` sources `~/.zshrc` in a non-interactive shell to load aliases. Key bindings, the prompt, and `GPG_TTY` need the tmux path.
- mise tools from `~/.config/mise/config.toml` (go, node, ruby, and so on) are not installed by `install.sh`. `mise ls` can list them as missing, and that is expected.
- `HISTFILE` is `~/.zsh/.zsh_history`, under a managed directory. Do not report history entries as drift.
