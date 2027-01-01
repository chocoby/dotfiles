#!/usr/bin/env bash

set -euo pipefail

script_dir="$(cd -P -- "$(dirname -- "$0")" && pwd -P)"
os="$(uname -s)"
arch="$(uname -m)"

case "${os}:${arch}" in
  Darwin:arm64) nix_system="aarch64-darwin" ;;
  Linux:x86_64) nix_system="x86_64-linux" ;;
  Linux:aarch64|Linux:arm64) nix_system="aarch64-linux" ;;
  *)
    echo "Unsupported platform: ${os}/${arch}" >&2
    exit 1
    ;;
esac

# nix.sh skips initialization when USER is unset (e.g. inside docker exec).
USER="${USER:-$(id -un)}"
export USER

prepend_path() {
  case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH="$1:$PATH" ;;
  esac
}

load_nix() {
  if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
    # shellcheck disable=SC1091
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
  elif [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
    # shellcheck disable=SC1091
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
  fi
  [ -d /run/current-system/sw/bin ] && prepend_path /run/current-system/sw/bin
  [ -d "/etc/profiles/per-user/$USER/bin" ] && prepend_path "/etc/profiles/per-user/$USER/bin"
  [ -d /nix/var/nix/profiles/default/bin ] && prepend_path /nix/var/nix/profiles/default/bin
  [ -d "$HOME/.nix-profile/bin" ] && prepend_path "$HOME/.nix-profile/bin"
  export PATH
}

# Minimal OS build prerequisites on Debian/Ubuntu (Neovim native plugins, mise Ruby builds, Nix unpack).
if [ "$os" = "Linux" ] && command -v apt-get >/dev/null 2>&1; then
  if ! command -v cc >/dev/null 2>&1 || ! command -v make >/dev/null 2>&1 || ! command -v xz >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y build-essential xz-utils
  fi
fi

load_nix

if ! command -v nix >/dev/null 2>&1; then
  if [ "$os" = "Linux" ] && [ ! -d /run/systemd/system ]; then
    # Containers and minimal VMs without systemd cannot run nix-daemon; use single-user Nix.
    if [ ! -d /nix ]; then
      sudo mkdir -m 0755 /nix
      sudo chown "$(id -un)" /nix
    fi
    sh <(curl -fsSL https://nixos.org/nix/install) --no-daemon
    mkdir -p "$HOME/.config/nix"
    if ! grep -qs 'experimental-features' "$HOME/.config/nix/nix.conf"; then
      printf 'experimental-features = nix-command flakes\n' >> "$HOME/.config/nix/nix.conf"
    fi
  else
    curl -sSfL https://channels.nixos.org/nix-latest/nix-installer | sh -s -- install --no-confirm --enable-flakes
  fi
  load_nix
fi

NIX_FLAGS=(--extra-experimental-features 'nix-command flakes')

# Clean up legacy manually-installed binaries and Option 1 profile entry so Home Manager does not collide.
rm -rf \
  "$HOME/.local/bin/diff-highlight" \
  "$HOME/.local/bin/ghq" \
  "$HOME/.local/bin/mise" \
  "$HOME/.local/bin/nvim" \
  "$HOME/.local/bin/starship" \
  "$HOME/.local/bin/tree-sitter" \
  "$HOME/local/AppImage/nvim" \
  "$HOME/local/AppImage/nvim.appimage" \
  "$HOME/local/bin/nvim"
nix "${NIX_FLAGS[@]}" profile remove dotfiles-packages 2>/dev/null || true

if [ "$os" = "Darwin" ]; then
  # Back up existing /etc shell rc files before first nix-darwin activation.
  for f in /etc/bashrc /etc/zshrc /etc/zprofile; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then
      sudo mv "$f" "${f}.before-nix-darwin"
    fi
  done

  if command -v darwin-rebuild >/dev/null 2>&1; then
    sudo -H env PATH="$PATH" darwin-rebuild switch --impure --flake "path:${script_dir}#default"
  else
    sudo -H env PATH="$PATH" \
      nix "${NIX_FLAGS[@]}" run "path:${script_dir}#darwin-rebuild" -- \
      switch --impure --flake "path:${script_dir}#default"
  fi
else
  nix "${NIX_FLAGS[@]}" run "path:${script_dir}#home-manager" -- \
    switch --impure -b hm-backup --flake "path:${script_dir}#default-${nix_system}"

  load_nix

  # Set Nix-managed zsh as the default login shell on Linux.
  ZSH_PATH="$HOME/.nix-profile/bin/zsh"
  if [ -x "$ZSH_PATH" ]; then
    if ! grep -qxF "$ZSH_PATH" /etc/shells; then
      echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null
    fi
    CURRENT_USER="$(id -un)"
    if [ "$(getent passwd "$CURRENT_USER" | cut -d: -f7)" != "$ZSH_PATH" ]; then
      sudo chsh -s "$ZSH_PATH" "$CURRENT_USER"
    fi
  fi
fi
