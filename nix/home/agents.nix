{ pkgs, lib, ... }:
let
  python = pkgs.python3.withPackages (ps: [ ps.tomli-w ]);
  mergeScript = ../lib/merge-agent-configs.py;
  claudeSettingsBase = ../../config/claude/settings.base.json;
  agentInstructions = ../../config/claude/agent-instructions.md;
in
{
  home.file = {
    ".claude/commands" = {
      source = ../../config/claude/commands;
      recursive = true;
    };
    ".claude/skills" = {
      source = ../../config/claude/skills;
      recursive = true;
    };
    ".claude/pstack-models.md".source = ../../config/claude/pstack-models.md;
    ".claude/statusline.sh".source = ../../config/claude/statusline.sh;
    ".codex/rules" = {
      source = ../../config/codex/rules;
      recursive = true;
    };
    ".gemini/antigravity-cli/statusline.sh" = {
      source = ../../config/gemini/antigravity-cli/statusline.sh;
      executable = true;
    };
  };

  home.activation.mergeAgentConfigs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run "${python}/bin/python3" "${mergeScript}" \
      --home "$HOME" \
      --claude-settings-base "${claudeSettingsBase}" \
      --agent-instructions "${agentInstructions}"
  '';

  home.activation.setupAgentPlugins = lib.hm.dag.entryAfter [ "mergeAgentConfigs" ] ''
    if [ "''${DOTFILES_SKIP_AGENT_PLUGINS:-0}" != "1" ]; then
      state_dir="$HOME/.local/state/dotfiles"

      if command -v agy >/dev/null 2>&1; then
        agy_stamp="$state_dir/plugins-agy.v1"
        if [ ! -f "$agy_stamp" ]; then
          if ! command -v npx >/dev/null 2>&1 && [ -d "$HOME/.local/share/mise/shims" ]; then
            PATH="$HOME/.local/share/mise/shims:$PATH"
            export PATH
          fi
          run npx --yes open-pstack@latest --only agy
          run agy plugin install https://github.com/DietrichGebert/ponytail
          if [ -z "''${DRY_RUN:-}" ]; then
            mkdir -p "$state_dir"
            : > "$agy_stamp"
          fi
        fi
      fi

      if command -v codex >/dev/null 2>&1; then
        codex_stamp="$state_dir/plugins-codex.v1"
        if [ ! -f "$codex_stamp" ]; then
          run codex plugin marketplace add michael-denyer/pstack-claude
          run codex plugin marketplace add DietrichGebert/ponytail
          run codex plugin add pstack@pstack-claude
          run codex plugin add ponytail@ponytail
          if [ -z "''${DRY_RUN:-}" ]; then
            mkdir -p "$state_dir"
            : > "$codex_stamp"
          fi
        fi
      fi

      if command -v rex >/dev/null 2>&1; then
        rex_stamp="$state_dir/plugins-rex.v1"
        if [ ! -f "$rex_stamp" ]; then
          run rex skill setup --agent claude --agent codex
          if [ -z "''${DRY_RUN:-}" ]; then
            mkdir -p "$state_dir"
            : > "$rex_stamp"
          fi
        fi
      fi
    fi
  '';
}
