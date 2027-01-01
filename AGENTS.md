# Nix Dotfiles

This repository manages dotfiles and CLI packages with **Nix Flakes**, **Home Manager**, and **nix-darwin** (macOS).
Editing files here does NOT affect `$HOME` until `./install.sh` (or `home-manager switch` / `darwin-rebuild switch`) is run.

## Repository layout

- `flake.nix` / `flake.lock` — flake inputs (`nixpkgs`, `home-manager`, `nix-darwin`, `tmux-loadavg`) and system/home outputs
- `nix/packages.nix` — cross-platform CLI packages
- `nix/darwin/` — macOS system & Homebrew configuration (`nix-darwin`)
- `nix/home/` — Home Manager modules (`shell`, `git`, `tmux`, `editor`, `scripts`, `agents`)
- `nix/lib/merge-agent-configs.py` — atomic merger for mutable Claude Code, Codex, and Antigravity CLI configs (`0600` preserved where required)
- `config/` — static dotfiles referenced by Home Manager modules

## Workflow

1. Edit Nix modules under `nix/` or static config files under `config/`
2. Verify evaluation with `nix flake check` (and Linux E2E with `verify-dotfiles` / `mise run test`)
3. Apply changes with `./install.sh` (or `home-manager switch --impure --flake .#default-<system>` / `sudo darwin-rebuild switch --impure --flake .#default`)
4. Verify the applied environment works, then commit
