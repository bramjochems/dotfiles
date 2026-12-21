#!/usr/bin/env bash
# Add a red "!" after the window name in the theme's window-status-format when the window has rung
# the bell (see .tmux.conf). A script file rather than an inline run-shell: run-shell expands #W and
# #{...} as formats before the shell sees them, so the inline sed never matched. Idempotent.
f=$(tmux show -gv window-status-format)
case "$f" in
  *window_bell_flag*) exit 0 ;;
esac
tmux set -g window-status-format "${f/ \#W / #W#\{?window_bell_flag,#[fg=#fb4934]!,\} }"
