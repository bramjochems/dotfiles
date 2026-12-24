#!/usr/bin/env bash
# dev-attach: attach the persistent shell of one project on this machine, starting it the first time.
# Run over ssh by the laptop's tmux-remote, one per laptop tmux window. The shell runs under dtach, so
# it and everything in it (Claude Code) keep running when the connection drops or the laptop sleeps;
# the next attach picks it up. dtach has no bar, keys or scrollback of its own: the laptop's tmux does
# all that (flat tmux). No detach key (-E): close the laptop window or lose the connection to detach.
#
#   dev-attach projects/meta/overview      a folder under ~
#   dev-attach --list                       the running sessions
set -euo pipefail
sockdir="$HOME/.cache/dtach"
mkdir -p "$sockdir"
if [ "${1:-}" = --list ]; then
  for s in "$sockdir"/*.sock; do [ -S "$s" ] && basename "$s" .sock | tr '_' '/'; done
  exit 0
fi
rel=${1:?usage: dev-attach <folder under ~>}
dir="$HOME/$rel"
[ -d "$dir" ] || { echo "dev-attach: no folder $dir on $(hostname)" >&2; exit 2; }
command -v dtach >/dev/null || { echo "dev-attach: dtach is not installed on $(hostname)" >&2; exit 2; }
sock="$sockdir/$(printf %s "$rel" | tr '/' '_').sock"
cd "$dir"
# DEV_ATTACH tells the bell (Claude hook, long commands) to ring on this terminal: the laptop's tmux
# then marks the window, as it does for local ones.
export DEV_ATTACH="$rel"
# Reattaching from a new window of the same size left the screen empty (seen 2026-12-24): programs such
# as Claude Code only redraw when the size really changes. So attach one row short, then set it right.
if [ -S "$sock" ] && tty=$(tty) && read -r rows _ < <(stty size) && [ "${rows:-0}" -gt 2 ]; then
  stty rows $((rows - 1))
  (sleep 0.5; stty rows "$rows" <"$tty") >/dev/null 2>&1 &
fi
exec dtach -A "$sock" -E -z -r winch bash
