#!/usr/bin/env bash
# claude-private-sync: keep ~/claude-private (private repo: global CLAUDE.md, voice file) the same on every
# machine: commit local edits, pull, push. Run by the user timer of the same name, every 15 minutes.
# Two machines that changed the same lines: the pull is undone, nothing is lost, and this fails (shown by
# `systemctl --user status claude-private-sync`) until someone merges by hand in ~/claude-private.
set -euo pipefail
cd "$HOME/claude-private"
exec 9>.git/sync.lock; flock -n 9 || exit 0
git add -A
git diff --cached --quiet || git commit -qm "Edits from $(hostname)"
# No network (laptop on the road): try again next time.
git fetch -q origin 2>/dev/null || { echo "GitHub not reachable, later"; exit 0; }
if ! git rebase -q origin/main; then
  git rebase --abort
  echo "same lines changed on two machines: merge by hand in ~/claude-private" >&2; exit 1
fi
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || git push -q origin HEAD:main
