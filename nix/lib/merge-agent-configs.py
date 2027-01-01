#!/usr/bin/env python3
"""Merge mutable AI agent configuration files while preserving runtime state.

Replaces chezmoi's modify_* templates and private_* (0600) files for:
- ~/.claude/CLAUDE.md (0600)
- ~/.claude/settings.json (preserves existing non-template hooks such as Rex)
- ~/.codex/AGENTS.md (0600)
- ~/.codex/config.toml (0600, preserves trust state & other hooks)
- ~/.codex/hooks.json (0600, idempotently updates PermissionRequest hook)
- ~/.gemini/antigravity-cli/settings.json (preserves other settings)
"""

import argparse
import json
import os
import tempfile
import tomllib
from pathlib import Path

import tomli_w


def atomic_write(path: Path, content: str, mode: int | None = None) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    # Replace symlink (e.g. from older configs) with a writable regular file.
    if not path.is_symlink() and path.exists():
        try:
            existing = path.read_text(encoding="utf-8")
            current_mode = path.stat().st_mode & 0o777
            if existing == content and (mode is None or current_mode == mode):
                return
        except OSError:
            pass

    fd, tmp_name = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.")
    tmp_path = Path(tmp_name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(content)
        if mode is not None:
            os.chmod(tmp_path, mode)
        else:
            os.chmod(tmp_path, 0o644)
        os.replace(tmp_path, path)
    except Exception:
        tmp_path.unlink(missing_ok=True)
        raise


def load_json(path: Path) -> dict:
    if not path.exists():
        return {}
    raw = path.read_text(encoding="utf-8").strip()
    if not raw:
        return {}
    data = json.loads(raw)
    return data if isinstance(data, dict) else {}


def merge_claude_settings(home: Path, base_settings_path: Path) -> None:
    target = home / ".claude" / "settings.json"
    settings = json.loads(base_settings_path.read_text(encoding="utf-8"))
    current = load_json(target)

    # Keep hook events installed by tools such as Rex; template events win on key collision.
    existing_hooks = current.get("hooks")
    if isinstance(existing_hooks, dict):
        merged_hooks = dict(existing_hooks)
        merged_hooks.update(settings.get("hooks", {}))
        settings["hooks"] = merged_hooks

    atomic_write(target, json.dumps(settings, indent=2, ensure_ascii=False) + "\n")


def merge_codex_config(home: Path) -> None:
    target = home / ".codex" / "config.toml"
    config: dict = {}
    if target.exists():
        raw = target.read_text(encoding="utf-8").strip()
        if raw:
            config = tomllib.loads(raw)

    # Remove only the old approval notification, keeping other hooks and trust state.
    hooks = config.get("hooks")
    if isinstance(hooks, dict):
        old_approval = {
            "hooks": [
                {"type": "command", "command": "bash ~/.codex/notify.sh approval"}
            ]
        }
        requests = hooks.get("PermissionRequest")
        if isinstance(requests, list):
            remaining = [item for item in requests if item != old_approval]
            if remaining:
                hooks["PermissionRequest"] = remaining
            else:
                hooks.pop("PermissionRequest", None)

    config["model"] = "gpt-6.3-astra"
    config["model_reasoning_effort"] = "medium"
    config["approval_policy"] = "on-request"
    config["approvals_reviewer"] = "auto_review"
    config["sandbox_mode"] = "workspace-write"
    config["notify"] = [str(home / ".local" / "bin" / "agent-notify"), "codex", "complete"]

    tui = config.get("tui")
    if not isinstance(tui, dict):
        tui = {}
        config["tui"] = tui
    tui["notifications"] = False
    tui["status_line"] = [
        "model-with-reasoning",
        "git-branch",
        "context-remaining",
        "five-hour-limit",
        "weekly-limit",
        "pull-request-number",
    ]

    atomic_write(target, tomli_w.dumps(config), mode=0o600)


def merge_codex_hooks(home: Path) -> None:
    target = home / ".codex" / "hooks.json"
    current = load_json(target)

    approval = {
        "hooks": [
            {"type": "command", "command": "~/.local/bin/agent-notify codex approval"}
        ]
    }
    old_approval = {
        "hooks": [
            {"type": "command", "command": "bash ~/.codex/notify.sh approval"}
        ]
    }

    hooks = current.get("hooks")
    if not isinstance(hooks, dict):
        hooks = {}
        current["hooks"] = hooks

    requests = hooks.get("PermissionRequest")
    if not isinstance(requests, list):
        requests = []

    filtered = [item for item in requests if item not in (approval, old_approval)]
    filtered.append(approval)
    hooks["PermissionRequest"] = filtered

    atomic_write(target, json.dumps(current, indent=2, ensure_ascii=False) + "\n", mode=0o600)


def merge_agy_settings(home: Path) -> None:
    target = home / ".gemini" / "antigravity-cli" / "settings.json"
    current = load_json(target)

    status_line = current.get("statusLine")
    if not isinstance(status_line, dict):
        status_line = {}
        current["statusLine"] = status_line

    current["agentMode"] = "auto"
    status_line["type"] = "command"
    status_line["command"] = "~/.gemini/antigravity-cli/statusline.sh"

    atomic_write(target, json.dumps(current, indent=2, ensure_ascii=False) + "\n")


def write_private_instructions(home: Path, instructions_path: Path) -> None:
    instructions = instructions_path.read_text(encoding="utf-8")
    claude_md = f"{instructions}\n@~/.claude/pstack-models.md\n"
    codex_md = f"# Codex Instructions\n\n{instructions}"

    atomic_write(home / ".claude" / "CLAUDE.md", claude_md, mode=0o600)
    atomic_write(home / ".codex" / "AGENTS.md", codex_md, mode=0o600)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--home", required=True)
    parser.add_argument("--claude-settings-base", required=True)
    parser.add_argument("--agent-instructions", required=True)
    args = parser.parse_args()

    home = Path(args.home)
    write_private_instructions(home, Path(args.agent_instructions))
    merge_claude_settings(home, Path(args.claude_settings_base))
    merge_codex_config(home)
    merge_codex_hooks(home)
    merge_agy_settings(home)


if __name__ == "__main__":
    main()
