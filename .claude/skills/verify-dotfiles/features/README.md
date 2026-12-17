# Dotfiles verification map

This directory is the maintained source for verifying what a user gets from these dotfiles. Read this index before driving, then use the matching feature file as the recipe.

## Baseline preconditions

- Container features need a finished `$V launch` (`V=.claude/skills/verify-dotfiles/scripts/verify.sh`, run from the repo root), whose last line is `ready: install.sh exited 0`.
- Scratch features need `$V fast` followed by `$V fast-apply <run-id>`, whose last line is `verify: all targets match`.
- Run `$V doctor <run-id>` before driving a container and stop on any error.
- Never drive the host `$HOME`, or a container this run did not start.

## Driving conventions

- Run shell commands through `$V sh` or `$V save`. Both use a login zsh with `~/.zshrc` loaded, as the user `ubuntu`.
- Run interactive behavior through tmux (`tui-start`, `keys`, `capture`). Wait by capturing until the expected text appears.
- Treat every command as literal.
- Send `C-c` before each typed command in tmux. A leftover key (such as a `q` sent to a pager that never opened) merges into the next line, and zsh's `correct` prompt (`[nyae]?`) then swallows the next key.
- Run `$V cleanup <run-id>` at the end. The evidence stays.

## Proof and skip reporting

- Shell proof is a `save` file. It holds the command, the output, and the exit code.
- Interactive proof is a `capture` file of the pane after the action.
- Record the run-id, the target (container or scratch), and the feature ID with each claim.
- Report the `darwin` branches and anything that needs real credentials (1Password, GitHub auth) as unverified, with the reason. Never cover them through a Linux stand-in.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph of user-visible behavior. Four H2 sections follow, in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with verify.sh`, and `Gotchas`.

## Features

- [Fresh install](./fresh-install.md) covers the `install.sh` bootstrap on bare Ubuntu: packages, the default shell, and tool binaries.
- [Zsh shell](./zsh-shell.md) covers the login shell's PATH, aliases, mise activation, and starship prompt.
- [Git config](./git-config.md) covers identity, SSH signing config, the diff-highlight pager, and ghq root.
- [Neovim](./neovim.md) covers `nvim` and the `vim` alias, with lazy.nvim plugins installed headless.
- [Claude Code config](./claude-config.md) covers the files under `~/.claude` and how `settings.json` merges with an existing file.
