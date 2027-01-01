# dotfiles

https://github.com/chocoby/dotfiles

Dotfiles and CLI packages managed with **Nix Flakes**, **Home Manager**, and **nix-darwin** (macOS), with language runtimes managed by **mise**.

## Install

```sh
git clone git@github.com:chocoby/dotfiles.git ~/src/github.com/chocoby/dotfiles
cd ~/src/github.com/chocoby/dotfiles
./install.sh
```

`install.sh` installs Nix if missing, applies **nix-darwin + Home Manager** on macOS (including Homebrew GUI casks) or **Home Manager** on Linux, and sets Nix-managed `zsh` as the login shell on Linux.

## Update

Update system packages, dotfiles, mise tools, and Neovim plugins:

```sh
mise run update-all
```

Update Nix flake inputs (`flake.lock`) and apply:

```sh
mise run update:nix
```

## Git hooks

- **prepare-commit-msg** : Add an issue id to commit comment from parsed branch name with [buranko](https://github.com/chocoby/buranko)

  ```sh
  ln -s ~/src/github.com/chocoby/dotfiles/git/hooks/prepare-commit-msg .git/hooks/
  ```
