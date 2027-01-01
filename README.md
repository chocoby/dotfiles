# dotfiles

https://github.com/chocoby/dotfiles

## Install

```sh
cd ~
sh -c "$(curl -fsLS get.chezmoi.io/lb)" -- init --apply git@github.com:chocoby/dotfiles.git
```

## Update

Update system packages, dotfiles, mise tools:

```sh
mise run update-all
```

Update Nix flake inputs (`flake.lock`) and apply CLI packages:

```sh
mise run update:nix
```

## Git hooks

- **prepare-commit-msg** : Add an issue id to commit comment from parsed branch name with [buranko](https://github.com/chocoby/buranko)

  ```sh
  ln -s "$(chezmoi source-path)/git/hooks/prepare-commit-msg" .git/hooks/
  ```
