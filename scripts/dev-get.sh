#!/usr/bin/env bash
# dev-get: copy files from a project on the dev box (default desk-dev) to the Windows Downloads folder,
# to print or send them. Run it on the laptop. Paths are relative to ~/projects there; globs work, quoted.
# A file of the same name already in Downloads is kept as <name>~.
#
#   dev-get some/project/output            a folder
#   dev-get 'some/project/output/*.pdf'    files by pattern
#   DEV_GET_TO=/tmp dev-get ...                             another target folder
set -euo pipefail
case "${1:-}" in ""|-h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
HOST="${MOVE_HOST:-desk-dev}"
TO="${DEV_GET_TO:-}"
if [[ -z "$TO" ]]; then
  up=$(cd /mnt/c && /mnt/c/Windows/System32/cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')
  [[ -n "$up" ]] || { echo "no Windows profile found; set DEV_GET_TO" >&2; exit 1; }
  TO="$(wslpath "$up")/Downloads"
fi
[[ -d "$TO" ]] || { echo "not a folder: $TO" >&2; exit 1; }
for p in "$@"; do
  p=${p%/}
  # --old-args: the dev box expands the pattern. No owner or mode: Windows has none.
  rsync -rt --backup --old-args --out-format='%n' "$HOST:projects/${p// /\\ }" "$TO/"
done
echo "in $TO"
