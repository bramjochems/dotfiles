#!/usr/bin/env bash
# tmux-task: jot a task for the chief-of-staff agent without leaving what you're doing.
# Ctrl-A t opens a small popup (see .tmux.conf): type one line, Enter appends it to the agent's inbox,
# which it sorts at the start of its next session. Empty line or Esc/Ctrl-C: nothing is written.
# TASK_INBOX overrides where the inbox lives.
set -euo pipefail

inbox="${TASK_INBOX:-$HOME/projects/prive/cos/inbox.md}"
[ -f "$inbox" ] || { mkdir -p "$(dirname "$inbox")"; printf '# Inbox\n' >"$inbox"; }

trap 'exit 0' INT
read -r -e -p "task> " line || exit 0
line="${line#"${line%%[![:space:]]*}"}"
[ -n "$line" ] || exit 0

# Make sure the file ends in a newline, and that a list starts after a blank line (markdown lint).
[ -z "$(tail -c1 "$inbox")" ] || printf '\n' >>"$inbox"
last=$(tail -n1 "$inbox")
[ -z "$last" ] || [[ $last == "- "* ]] || printf '\n' >>"$inbox"
printf -- '- %s (%s)\n' "$line" "$(date '+%F %H:%M')" >>"$inbox"
mkdir -p "$HOME/.local/state/habits" && date +%F >>"$HOME/.local/state/habits/task"
