## Language

- Japanese responses: write in 常体 (plain style, である調)

## Code Standards

- Add spaces between Japanese and alphanumeric characters
- Use half-width parentheses () instead of full-width （） (surround with spaces per the spacing rule above)
- Follow existing conventions in nearby files (style, naming, structure)

## Commit Convention

- Always commit in a single line — no body, no footer.
- If the project defines its own commit convention (CONTRIBUTING.md, recent `git log`, commit hooks, etc.), follow it (still one line).
- Otherwise, use Conventional Commits: `<type>(<scope>): <subject>` (scope optional).

## Git Signing and Authentication (1Password)

Git uses 1Password for signing and SSH authentication. If either hangs:
- Signing: retry with `--no-gpg-sign` and report unsigned commits.
- Authentication: continue local work, then retry the network step once at the end.

Report any unfinished steps and ask the user to unlock 1Password if needed. Never disable signing in Git config.

<!-- OMC:IMPORT:START -->
@CLAUDE-omc.md
<!-- OMC:IMPORT:END -->
