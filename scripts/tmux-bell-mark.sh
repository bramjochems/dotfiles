#!/usr/bin/env bash
# Marks in the theme's window list (see .tmux.conf), put in before the window name:
#   - a bold yellow "!" when the window rang its bell. Yellow, not red: red hardly shows on the grey of
#     windows that are not on screen, which are the only ones that get the mark;
#   - the name in blue when the window works on another machine (@host, set by tmux-project).
# A script file rather than an inline run-shell: run-shell expands #W and #{...} as formats before the
# shell sees them. The theme's own formats are kept in @theme-*-format, so running this again (config
# reload, or by hand) starts from them and never adds a mark twice.
apply() { # option, mark to put before " #W"
  local opt=$1 mark=$2 f saved
  f=$(tmux show -gv "$opt")
  saved=$(tmux show -gqv "@theme-$opt")
  if [[ $f == *'@host'* || $f == *window_bell_flag* ]]; then
    [ -n "$saved" ] || return 0 # marked, but by an older version of this script: leave it
    f=$saved
  else
    tmux set -g "@theme-$opt" "$f"
  fi
  tmux set -g "$opt" "${f/ \#W/ ${mark}#W}"
}
bell='#{?window_bell_flag,#[fg=#fabd2f]#[bold]!#[nobold]#[fg=#ebdbb2] ,}'
apply window-status-format "${bell}#{?@host,#[fg=#83a598],}"
apply window-status-current-format '#{?@host,#[fg=#076678],}'
