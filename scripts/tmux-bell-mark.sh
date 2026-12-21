#!/usr/bin/env bash
# Put a bold yellow "!" before the window name in the theme's window-status-format when the window
# has rung the bell (see .tmux.conf). Yellow, not red: red hardly shows on the grey of windows that
# are not on screen, which are the only ones that get the mark. A script file rather than an inline
# run-shell: run-shell expands #W and #{...} as formats before the shell sees them. Replaces an
# earlier mark, so running it again (config reload) is safe.
f=$(tmux show -gv window-status-format)
open='#{?window_bell_flag,'
if [[ $f == *"$open"* ]]; then
  rest=${f#*"$open"}
  f="${f%%"$open"*}${rest#*,\}}"
fi
mark='#[fg=#fabd2f]#[bold]!#[nobold]#[fg=#ebdbb2] '
tmux set -g window-status-format "${f/ \#W / ${open}${mark},\}#W }"
