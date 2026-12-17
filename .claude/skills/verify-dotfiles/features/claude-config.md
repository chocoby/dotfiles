# Claude Code config

Claude Code reads `~/.claude/`. The repo manages `CLAUDE.md` (private, 0600), `rules/`, `skills/`, `commands/`, the `.omc` config, and `settings.json` through a modify template. The template writes the repo's settings and keeps any `hooks` events that are already in the file, such as hooks that Rex installs.

## Sub-features

- `claude-files` means `~/.claude/CLAUDE.md`, `~/.claude/rules/pstack-models.md`, and the managed skills and commands exist, with `CLAUDE.md` at mode 600.
- `claude-settings` means `~/.claude/settings.json` is valid JSON with the template's top-level keys and values, plus any hook events merged in from the existing file.
- `claude-hooks-merge` means a hook event that is already in `settings.json` and absent from the template survives an apply.
- `claude-notify` means `~/.claude/commands/notify.sh` is in place for the `Notification` and `Stop` hooks, which run it with `bash`.

## How to get to it (user POV)

- Run `chezmoi apply` on a machine where Claude Code has already written `settings.json`.
- Start `claude` after an apply. Starting it needs auth, so it is not driven here.

## Driving it with verify.sh

Preconditions:

- A scratch run: `$V fast` printed `<run-id>`. Let `D=/tmp/verify-dotfiles-<run-id>/home` (or `$TMPDIR/...`, as `fast` printed).

- **Seed an existing settings file.** Run `mkdir -p $D/.claude && echo '{"hooks":{"SessionStart":[{"matcher":"","hooks":[{"type":"command","command":"echo seeded"}]}]},"seededKey":"x"}' > $D/.claude/settings.json`. This stands in for a file that Claude Code or Rex wrote before.
- **Apply.** Run `$V fast-apply <run-id>`. The last line is `verify: all targets match`.
- **Merge result.** Run `jq '.hooks | keys' $D/.claude/settings.json; jq -r '.hooks.SessionStart[0].hooks[0].command' $D/.claude/settings.json; jq 'has("seededKey")' $D/.claude/settings.json`. The keys include `SessionStart` alongside the template's `Notification` and `Stop`, the command prints `echo seeded`, and `seededKey` is `false` because keys outside `hooks` come only from the template.
- **Files and modes.** Run `stat -c '%a %n' $D/.claude/CLAUDE.md $D/.claude/commands/notify.sh; ls $D/.claude/rules $D/.claude/skills`. The modes are `600` and `644` (or `664`, depending on umask). `notify.sh` has no `executable_` prefix, so it is not executable, which is fine because the hooks run it through `bash`. `pstack-models.md` is listed, and the managed skills are listed.
- **Proof.** Save that output with `... > ~/.local/state/verify-dotfiles/<run-id>/claude-config.txt 2>&1`.

## Gotchas

- Scratch apply excludes scripts, which is right here. Never apply to the host `~/.claude` to test the merge, because that overwrites the live settings.
- The merge keeps hook events from the existing file, and a template event wins on a key collision. Only non-template events prove that the merge works.
- Use a seeded key the template does not define. `theme` is in the template, so it survives with the template's value and proves nothing.
- `.claude/` at the repo root is project config for this repo, not a target. Only `dot_claude/` maps to `~/.claude`.
