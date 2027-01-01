# Fresh install

A user on a bare Ubuntu machine runs `install.sh` (or the README's `chezmoi init --apply`). The result is a machine where every managed file is in place, Nix CLI packages and minimal apt prerequisites are installed, and Nix-managed zsh is the login shell.

## Sub-features

- `install-exit` means `install.sh` finishes with exit 0 on bare Ubuntu 26.04 (the `test/Dockerfile` base image).
- `install-verify` means `chezmoi verify` reports that every target matches afterward.
- `install-shell` means the user's login shell in `/etc/passwd` is Nix-managed zsh (`~/.nix-profile/bin/zsh`).
- `install-tools` means `fzf`, `gcloud`, `rg`, `jq`, `tmux`, `gh`, `ghq`, `mise`, `nix`, `nvim`, `starship`, `tree-sitter`, `diff-highlight`, and `zsh` resolve on PATH.

## How to get to it (user POV)

- Run `./install.sh` from a clone of the repo. The container entrypoint does exactly this.
- Run `chezmoi init --apply <repo>` as in README.md. That path needs GitHub SSH auth, so the container cannot drive it.

## Driving it with verify.sh

Preconditions:

- `$V launch` ran in the background and printed `ready: install.sh exited 0`.

- **Install exit.** Run `$V launch`. `install.exit` in the evidence directory contains `0`, and `install.log` ends without an error from a `run_onchange_*` script.
- **Doctor.** Run `$V doctor <run-id>`. It prints `login:   /home/ubuntu/.nix-profile/bin/zsh` and `verify:  all targets match`.
- **Tools.** Run `$V save <run-id> tools 'for t in fzf gcloud rg jq tmux gh ghq mise nix nvim starship tree-sitter diff-highlight zsh; do command -v $t || echo "MISSING $t"; done'`. No `MISSING` line appears, and the exit code is 0.
- **Re-apply is idempotent.** Run `$V save <run-id> reapply 'chezmoi apply && chezmoi verify && echo OK'`. The output ends with `OK`, and no `run_onchange` script re-runs (the log shows no `+ sudo apt-get` or `+ nix`).

## Gotchas

- The install took about 1 minute with a cached image, and it pulls latest upstream releases. Run `launch` in the background, and read `install.log` before blaming the change.
- `run_onchange_*` scripts re-run only when their rendered content changes. A second apply proves idempotence, not the first-run path.
- `install.sh` installs chezmoi from get.chezmoi.io when it is missing, so the chezmoi in the container is the latest, not the host's version.
- The tmux plugin install is `|| true` in its script. A broken TPM does not fail the install, so check `~/.tmux/plugins` separately when it matters.
