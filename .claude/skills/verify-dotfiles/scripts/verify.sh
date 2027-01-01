#!/bin/sh
# Drive these dotfiles on a fresh Ubuntu container (or a scratch destination)
# and keep the proof under ~/.local/state/verify-dotfiles/<run-id>/.
# Usage: see .claude/skills/verify-dotfiles/SKILL.md

set -eu

SRC="$(cd -P -- "$(dirname -- "$0")/../../../.." && pwd -P)"
IMAGE=chezmoi-dotfiles-test
EVIDENCE_ROOT="${HOME}/.local/state/verify-dotfiles"
SESSION=verify

die() { echo "verify.sh: $*" >&2; exit 1; }
need_id() { [ -n "${1:-}" ] || die "missing <run-id>"; }
container() { echo "verify-dotfiles-$1"; }
evidence() { echo "${EVIDENCE_ROOT}/$1"; }
fast_dest() { echo "${TMPDIR:-/tmp}/verify-dotfiles-$1"; }

# Run a command in the container as the ubuntu user, in a login zsh with
# ~/.zshrc loaded, the way a user's terminal would.
NIX_PATH_PREFIX='PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH"'
in_shell() {
	c="$1"; shift
	docker exec "$c" sh -c "${NIX_PATH_PREFIX} exec zsh -l -c 'source ~/.zshrc >/dev/null 2>&1; eval \"\$1\"' zsh \"\$1\"" sh "$*"
}

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
launch)
	id="$(date +%Y%m%d-%H%M%S)"
	c="$(container "$id")"; ev="$(evidence "$id")"
	mkdir -p "$ev"
	docker build -t "$IMAGE" "$SRC/test" >"$ev/build.log" 2>&1 || die "image build failed, see $ev/build.log"
	# shellcheck disable=SC2086
	docker run -d --name "$c" --label verify-dotfiles=1 ${VERIFY_DOCKER_ARGS:-} \
		-v "$SRC:/src:ro" --entrypoint sleep "$IMAGE" infinity >/dev/null
	echo "run-id: $id"
	echo "evidence: $ev"
	echo "installing (log: $ev/install.log)"
	set +e
	docker exec "$c" /usr/local/bin/entrypoint.sh >"$ev/install.log" 2>&1
	status=$?
	set -e
	echo "$status" >"$ev/install.exit"
	[ "$status" -eq 0 ] || die "install.sh exited $status, see $ev/install.log"
	echo "ready: install.sh exited 0"
	;;
doctor)
	id="${1:-}"; need_id "$id"; c="$(container "$id")"
	docker info >/dev/null 2>&1 || die "docker daemon not reachable"
	[ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" = true ] || die "$c is not running"
	[ "$(docker inspect -f '{{index .Config.Labels "verify-dotfiles"}}' "$c")" = 1 ] || die "$c was not started by verify.sh"
	mount="$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/src"}}{{.Source}}{{end}}{{end}}' "$c")"
	[ "$mount" = "$SRC" ] || die "$c mounts $mount, not $SRC"
	[ "$(cat "$(evidence "$id")/install.exit" 2>/dev/null)" = 0 ] || die "install did not finish with exit 0"
	echo "source:  $SRC ($(git -C "$SRC" rev-parse --short HEAD)$(git -C "$SRC" diff --quiet HEAD || echo ', dirty'))"
	# The install copied /src at launch; edits made since then are not applied.
	docker exec "$c" diff -rq --no-dereference --exclude=.git --exclude=.omc /src /home/ubuntu/.local/share/chezmoi >/dev/null \
		|| die "source changed since launch; cleanup and launch again (see: docker exec $c diff -rq --no-dereference --exclude=.git --exclude=.omc /src /home/ubuntu/.local/share/chezmoi)"
	in_shell "$c" 'echo "login:   $(getent passwd ubuntu | cut -d: -f7)"; echo "chezmoi: $(chezmoi --version | cut -d, -f1)"'
	if in_shell "$c" 'chezmoi verify' >/dev/null 2>&1; then echo "verify:  all targets match"; else echo "verify:  targets drifted (run: verify.sh sh $id 'chezmoi diff')"; fi
	;;
sh)
	id="${1:-}"; need_id "$id"; shift
	in_shell "$(container "$id")" "$*"
	;;
tui-start)
	id="${1:-}"; need_id "$id"
	docker exec "$(container "$id")" sh -c "${NIX_PATH_PREFIX} exec tmux new-session -d -s \"\$1\" -x 160 -y 40 zsh -l" sh "$SESSION"
	;;
keys)
	id="${1:-}"; need_id "$id"; shift
	docker exec "$(container "$id")" sh -c "s=\"\$1\"; shift; ${NIX_PATH_PREFIX} exec tmux send-keys -t \"\$s\" \"\$@\"" sh "$SESSION" "$@"
	;;
capture)
	id="${1:-}"; need_id "$id"; name="${2:?missing <name>}"
	out="$(evidence "$id")/$name.txt"
	mkdir -p "$(dirname "$out")"
	docker exec "$(container "$id")" sh -c "${NIX_PATH_PREFIX} exec tmux capture-pane -p -t \"\$1\"" sh "$SESSION" >"$out"
	cat "$out"
	;;
save)
	id="${1:-}"; need_id "$id"; name="${2:?missing <name>}"; shift 2
	out="$(evidence "$id")/$name.txt"
	mkdir -p "$(dirname "$out")"
	set +e
	{ echo "\$ $*"; in_shell "$(container "$id")" "$*" 2>&1; echo "exit: $?"; } >"$out"
	set -e
	cat "$out"
	;;
fast)
	id="$(date +%Y%m%d-%H%M%S)-fast"
	d="$(fast_dest "$id")"; ev="$(evidence "$id")"
	mkdir -p "$d/home" "$ev"
	echo "run-id: $id"
	echo "destination: $d/home"
	echo "evidence: $ev"
	;;
fast-apply)
	id="${1:-}"; need_id "$id"; d="$(fast_dest "$id")"
	[ -d "$d/home" ] || die "no fast destination for $id"
	set -- --source "$SRC" --destination "$d/home" --persistent-state "$d/state.boltdb" --config "$d/chezmoi.toml"
	chezmoi apply --exclude scripts --no-tty "$@" >"$(evidence "$id")/apply.log" 2>&1 \
		|| die "apply failed, see $(evidence "$id")/apply.log"
	chezmoi verify --exclude scripts "$@" && echo "verify: all targets match"
	;;
cleanup)
	id="${1:-}"; need_id "$id"
	c="$(container "$id")"
	if docker inspect "$c" >/dev/null 2>&1; then
		[ "$(docker inspect -f '{{index .Config.Labels "verify-dotfiles"}}' "$c")" = 1 ] || die "$c was not started by verify.sh; not removing"
		docker rm -f "$c" >/dev/null && echo "removed container $c"
	fi
	d="$(fast_dest "$id")"
	[ -d "$d" ] && rm -rf -- "$d" && echo "removed $d"
	echo "evidence kept: $(evidence "$id")"
	ls "$(evidence "$id")"
	;;
*)
	die "usage: verify.sh launch | fast | doctor|sh|tui-start|keys|capture|save|fast-apply|cleanup <run-id> ..."
	;;
esac
