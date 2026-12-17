# Git config

Git reads `~/.config/git/config`, rendered from `dot_config/git/config.tmpl`. It sets identity, SSH commit signing, the diff-highlight pager, the ghq root, and an include of `~/.gitconfig_local`. Git helper scripts and aliases come from the shell.

## Sub-features

- `git-identity` means `user.name` and `user.email` are set.
- `git-signing` means `gpg.format=ssh`, `commit.gpgsign=true`, and an `allowedSignersFile` that exists.
- `git-pager` means `git diff` and `git log` page through `diff-highlight`, which is on PATH.
- `git-ghq` means `ghq root` is `~/src`.
- `git-defaults` means `init.defaultBranch=main` and `pull.rebase=false`.

## How to get to it (user POV)

- Run `git` in any repository from the login shell.
- Run `ghq get` or `ghq root`.

## Driving it with verify.sh

Preconditions:

- The container is ready, and `$V doctor <run-id>` passes.

- **Effective config.** Run `$V save <run-id> git-config 'git config --show-origin --get-regexp "^(user|gpg|commit|init|pull)\."'`. Every key resolves from `/home/ubuntu/.config/git/config`, `gpg.format` is `ssh`, and `commit.gpgsign` is `true`.
- **Signers file.** Run `$V save <run-id> git-signers 'test -s "$(git config gpg.ssh.allowedSignersFile | sed "s|^~|$HOME|")" && echo present'`. The output is `present`.
- **Pager.** Git pages only on a terminal, so drive the pager through tmux. Run `$V tui-start <run-id>`, then `$V keys <run-id> 'cd $(mktemp -d) && git init -q && printf "foo bar\n" >f && git add f && git -c commit.gpgsign=false commit -qm i && printf "foo baz\n" >f && git diff' Enter`, then `$V capture <run-id> git-pager`. The pane shows `less` paging the diff, with `-foo bar` and `+foo baz`. Quit with `$V keys <run-id> q`.
- **Highlight.** Run `$V save <run-id> git-highlight 'cd $(mktemp -d) && git init -q && printf "foo bar\n" >f && git add f && git -c commit.gpgsign=false commit -qm i && printf "foo baz\n" >f && git diff | diff-highlight'`. Only the changed characters are wrapped in reverse video (`ESC[7m`...`ESC[27m`).
- **ghq.** Run `$V save <run-id> git-ghq 'ghq root'`. The output is `/home/ubuntu/src`.

## Gotchas

- Signing uses a 1Password SSH key. The container has no agent, so a signed commit fails there. That is expected, so pass `-c commit.gpgsign=false` for throwaway commits. Real signing stays unverified.
- The macOS `op-ssh-sign` program line exists only in the `darwin` render. Linux output does not contain it.
- `~/.gitconfig_local` is not managed. Its absence is expected.
- `less` and the `en_US.UTF-8` locale come from `test/Dockerfile`, not from the install scripts. On a machine without them, `git diff` fails with `less: not found`, and Perl (`diff-highlight`) warns `Setting locale failed`.
