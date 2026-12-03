#!/usr/bin/env bash
# wrap.sh — the mechanical half of /wrap. Same state dir as /status: <main checkout>/.status/
# (a worktree uses its main checkout's, a plain folder its own; override STATUS_STATE_DIR), kept out
# of git through .git/info/exclude.
#
#   wrap.sh prep               state dir, the current next.md, the inbox, whether a handoff exists
#   wrap.sh next    < items    replace next.md with these "- …" lines; over the cap (10) it refuses, writing nothing
#   wrap.sh handoff < doc      write handoff.md; the previous one becomes handoff.prev.md
set -uo pipefail
CAP=${WRAP_NEXT_CAP:-10}

if common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
  main_root=$(dirname "$common")
else
  common=""; main_root=$PWD
fi
state_dir=${STATUS_STATE_DIR:-$main_root/.status}
mkdir -p "$state_dir"
if [ -n "$common" ] && [ -z "${STATUS_STATE_DIR:-}" ]; then
  mkdir -p "$common/info"; grep -qxF '.status/' "$common/info/exclude" 2>/dev/null || printf '.status/\n' >> "$common/info/exclude"
fi
project=$(basename "$main_root")
atomic() { cat > "$1.tmp" && mv "$1.tmp" "$1"; }

case "${1:-}" in
  prep)
    echo "state dir: $state_dir · project: $project · today: $(date +%F)"
    echo; echo "## next.md (now)"; cat "$state_dir/next.md" 2>/dev/null || echo "(none yet)"
    echo; echo "## waiting.md (the inbox)"; grep -E '^- ' "$state_dir/waiting.md" 2>/dev/null || echo "(empty)"
    echo; echo "## handoff.md"
    if [ -f "$state_dir/handoff.md" ]; then echo "exists, written $(date -r "$state_dir/handoff.md" '+%a %d %b %H:%M'); /wrap replaces it and keeps it as handoff.prev.md"
    else echo "none"; fi
    ;;
  next)
    # Over the cap nothing is dropped: the owner decides what goes (owner, 2026-11-25). Write nothing,
    # name the overflow, and exit 3 so /wrap brings the full list to the owner.
    items=$(grep -E '^- ' || true)
    n=$(printf '%s\n' "$items" | grep -cE '^- ' || true)
    if [ "$n" -gt "$CAP" ]; then
      echo "REFUSED: $n items, over the cap of $CAP; next.md unchanged. Bring all $n to the owner and agree what goes" >&2
      echo "(done elsewhere, tracked in a plan or issue, merged into one line, or a higher cap); nothing is dropped unasked." >&2
      exit 3
    fi
    { echo "# $project · left for later"; echo; [ -n "$items" ] && printf '%s\n' "$items"; } | atomic "$state_dir/next.md"
    echo "next.md: $n items → $state_dir/next.md"
    ;;
  handoff)
    [ -f "$state_dir/handoff.md" ] && mv "$state_dir/handoff.md" "$state_dir/handoff.prev.md"
    atomic "$state_dir/handoff.md"
    echo "handoff.md written → $state_dir/handoff.md$([ -f "$state_dir/handoff.prev.md" ] && echo " (previous kept as handoff.prev.md)")"
    ;;
  *) echo "usage: wrap.sh prep | next < items | handoff < doc" >&2; exit 2 ;;
esac
