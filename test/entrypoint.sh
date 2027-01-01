#!/bin/sh

# -e: exit on error
# -u: exit on unset variables
set -eu

SRC_DIR=/src
DEST_DIR="${HOME}/.local/share/dotfiles"

# /src is mounted read-only, so copy it to a writable local checkout.
mkdir -p "${DEST_DIR}"
tar -c -C "${SRC_DIR}" --exclude=./.git --exclude=./.omc . | tar -x -C "${DEST_DIR}"

"${DEST_DIR}/install.sh"

PATH="${HOME}/.nix-profile/bin:/nix/var/nix/profiles/default/bin:${PATH}"
export PATH

exec zsh -l -s <<'EOF'
missing=()
for c in diff-highlight fzf gcloud gh ghq home-manager jq mise nix nvim rg starship tmux tree-sitter zsh; do
  whence -p $c >/dev/null || missing+=($c)
done
for f in \
  ~/.zprofile \
  ~/.zshrc \
  ~/.config/git/config \
  ~/.config/tmux/tmux.conf \
  ~/.config/nvim/init.lua \
  ~/.claude/CLAUDE.md \
  ~/.claude/settings.json \
  ~/.codex/AGENTS.md \
  ~/.codex/config.toml \
  ~/.codex/hooks.json \
  ~/.gemini/antigravity-cli/settings.json \
  ~/.local/share/nvim/site/parser/{go,lua,tsx,javascript,typescript,ruby,bash,markdown,markdown_inline}.so
do
  [[ -e $f ]] || missing+=($f)
done
if (( $#missing )); then
  print -u2 "missing after install: $missing"
  exit 1
fi
print "install check: ok"
EOF
