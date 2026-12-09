#!/usr/bin/env bash
# tmux-notes: a scratch notes file in a popup that keeps its state, like Notepad.
# Ctrl-A n shows it, Ctrl-A n again hides it (see .tmux.conf). nvim keeps running in a tmux
# session "notes" in between, and every change is written to disk at once: nothing to save.
# NOTES_FILE overrides where the file lives.
set -euo pipefail

notes="${NOTES_FILE:-$HOME/projects/prive/notes/inbox.md}"
mkdir -p "$(dirname "$notes")" "$HOME/.local/state/habits"
date +%F >>"$HOME/.local/state/habits/notes"

exec env -u TMUX tmux new-session -A -s notes \
  nvim -c 'set autowriteall' \
  -c 'autocmd TextChanged,InsertLeave,FocusLost,BufLeave * silent! update' "$notes" \; \
  set-option status off
