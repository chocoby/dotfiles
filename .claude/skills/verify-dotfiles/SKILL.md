---
name: verify-dotfiles
description: Prove a change to these chezmoi dotfiles works by applying them to a fresh Ubuntu 26.04 container (or a scratch destination) and driving the result as a user would - login zsh, git, Neovim, tmux, Claude Code config. Use before committing or claiming a dotfiles change works, and whenever a chezmoi apply, install script, or shell/tool config needs end-to-end proof.
---

# Verify dotfiles

The "app" is this chezmoi source directory. A user touches it by running `install.sh` (`chezmoi init --apply`) on a machine, then living in the resulting login shell and tools. Verification reproduces that on a disposable target and drives the result.

All commands run from the repo root through the helper `.claude/skills/verify-dotfiles/scripts/verify.sh` (below: `V=.claude/skills/verify-dotfiles/scripts/verify.sh`).

## Never touch the live machine

The host `$HOME` is the user's real environment. Never verify with a bare `chezmoi apply` on the host: it runs the `run_onchange_*` scripts (`sudo apt`, `chsh`, downloads) and overwrites live config. Verify only in a container or a scratch destination that this run created.

## Two targets

| Target | Covers | Cost |
| --- | --- | --- |
| **Container** (`launch`) | The real user path: `test/entrypoint.sh` -> `install.sh` -> `chezmoi init --apply` on bare Ubuntu, including every Linux `run_onchange_*` script. Then drive the shell and tools. | about 1 min with a cached image (measured), longer on a cold build; network-heavy |
| **Scratch** (`fast`) | Template rendering, file mapping (`dot_`, `private_`, `executable_`, `modify_`), target modes. `--exclude scripts`: no packages, no plugins. | seconds |

Use scratch for file and template changes, and the container for anything touching `.chezmoiscripts/`, `install.sh`, `test/`, PATH, or tool behavior. Scratch is a stand-in: never report a script, package, or tool behavior as verified from it.

## Launch

Container:

```sh
$V launch            # builds test/ image, starts container, runs install; prints run-id
```

Run it in the background, because a cold image build can exceed a 2-minute tool timeout. It prints `run-id: <id>` first and `ready: install.sh exited 0` last. Ready means the full install, including every script, finished with exit 0. Any other ending prints the log path. The container mounts this checkout read-only at `/src`, and the entrypoint copies it, uncommitted changes included, so you test the working tree.

Scratch:

```sh
$V fast                 # prints run-id and an empty destination
$V fast-apply <run-id>  # chezmoi apply + chezmoi verify into it, scripts excluded
```

## Doctor

```sh
$V doctor <run-id>
```

This check is read-only. It confirms that the Docker daemon is up, the container is running with this run's `verify-dotfiles` label, `/src` is this checkout, and install exited 0. It also checks that the container's copy of the source still matches `/src`, so an edit made after launch fails here: run cleanup and launch again. It prints the source revision (and whether it is dirty), the login shell, and the chezmoi version, then runs `chezmoi verify` in the container. Run it first and whenever output looks wrong. Drive nothing it rejects.

## Drive

- `$V sh <run-id> '<cmd>'` runs `<cmd>` as user `ubuntu` in a login zsh with `~/.zshrc` loaded, so aliases, PATH, mise, and starship are all active.
- `$V save <run-id> <name> '<cmd>'` does the same and writes the command, output, and exit code to the evidence directory.
- For interactive behavior such as prompts, key bindings, and the tmux status line, use tmux inside the container:
  - `$V tui-start <run-id>` opens a 160x40 tmux session `verify` running `zsh -l`.
  - `$V keys <run-id> 'echo hi' Enter` sends tmux key names.
  - `$V capture <run-id> <name>` saves the pane text to evidence and prints it.

  Wait for the expected text with a capture, not a fixed sleep.

Recipes per feature are in [features/README.md](features/README.md). Drive every entry point a feature lists.

## Evidence

Evidence lives in `~/.local/state/verify-dotfiles/<run-id>/`, outside the repo. Anything non-dot in the repo root becomes a managed target, and the entrypoint tars the whole tree. Every run gets:

- Container runs: `build.log`, `install.log`, and `install.exit`.
- Scratch runs: `apply.log`.
- Your `save` and `capture` files.

Proof standards:

- Drive the real user path: a login shell, real commands, real key presses. Never assert by reading source files.
- Capture the action and the resulting state. `save` records both the command and its output.
- Check side effects, not only output: file modes, symlinks, `getent passwd` shell, `chezmoi verify`.
- Report the run-id, the target (container or scratch), and the evidence paths.

## Cleanup

```sh
$V cleanup <run-id>
```

Removes only this run's container (refusing one without the `verify-dotfiles` label) and its scratch destination. It never kills by name pattern, and it keeps and lists the evidence directory. Run it after every run, failed ones included. The `chezmoi-dotfiles-test` image is shared with `mise run test` and stays.

## Limits

- The `darwin` template branches (Homebrew, 1Password `op-ssh-sign`, `run_onchange_*-mac.sh`) cannot be driven from Linux. Report them as unverified.
- `run_onchange_after_setup-rex.sh` runs only when `rex` is on PATH, which it is not in the container.
- The install pulls latest releases (Neovim, mise, starship, gh, ghq). A failure can come from upstream. Check `install.log` before blaming the change.
- `mise run test` is the CI-style pass/fail check for the same install, and it discards the container. Use this skill when you need to drive the result.
