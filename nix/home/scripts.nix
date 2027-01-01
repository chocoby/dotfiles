{ pkgs, ... }:
let
  systemUpdateScript =
    if pkgs.stdenv.hostPlatform.isDarwin then
      ''
        #!/bin/bash

        set -e
        set -o pipefail

        brew update && brew upgrade --no-ask --greedy-auto-updates

        if command -v claude >/dev/null 2>&1; then
          claude update
        fi
      ''
    else
      ''
        #!/bin/bash

        set -e
        set -o pipefail

        if [ -r /etc/os-release ]; then
          # shellcheck disable=SC1091
          . /etc/os-release
        fi

        case "''${ID:-}" in
          ubuntu|debian)
            sudo apt-get update && sudo apt-get upgrade -y
            ;;
          *)
            echo "Unsupported Linux distribution: ''${ID:-unknown}" >&2
            exit 1
            ;;
        esac

        if command -v claude >/dev/null 2>&1; then
          claude update
        fi
      '';
in
{
  home.file = {
    ".local/bin/agent-notify" = {
      source = ../../config/local/bin/agent-notify;
      executable = true;
    };
    ".local/bin/git-commit-with-claude" = {
      source = ../../config/local/bin/git-commit-with-claude;
      executable = true;
    };
    ".local/scripts/system-update.sh" = {
      text = systemUpdateScript;
      executable = true;
    };
  };
}
