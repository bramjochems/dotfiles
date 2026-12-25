#!/usr/bin/env bash
# Marks in the theme's window list (see .tmux.conf), put in before the window name:
#   - a bold yellow "!" when the window rang its bell. Yellow, not red: red hardly shows on the grey of
#     windows that are not on screen, which are the only ones that get the mark;
#   - the name in blue when the window works on another machine (@host, set by tmux-project); when that
#     window is the active one, its whole highlight turns blue instead of the theme's yellow (blue text on
#     yellow was hard to read).
# And in the theme's right-hand slot, where the laptop's own name always stood: the machine the active pane is
# on, in blue when that is not the laptop ("ssh" after an ssh typed by hand: tmux doesn't know where to).
# A script file rather than an inline run-shell: run-shell expands #W and #{...} as formats before the
# shell sees them. The theme's own formats are kept in @theme-*-format, so running this again (config
# reload, or by hand) starts from them and never adds a mark twice.
apply() { # option, mark to put before " #W", optional: highlight colour to switch to blue on @host
  local opt=$1 mark=$2 hl=${3:-} f saved
  f=$(tmux show -gv "$opt")
  saved=$(tmux show -gqv "@theme-$opt")
  if [[ $f == *'@host'* || $f == *window_bell_flag* ]]; then
    [ -n "$saved" ] || return 0 # marked, but by an older version of this script: leave it
    f=$saved
  else
    tmux set -g "@theme-$opt" "$f"
  fi
  f=${f/ \#W/ ${mark}#W}
  [ -n "$hl" ] && f=${f//"$hl"/"#{?@host,#83a598,$hl}"} && f=${f//fg=#504945/"fg=#{?@host,#282828,#504945}"}
  tmux set -g "$opt" "$f"
}
bell='#{?window_bell_flag,#[fg=#fabd2f]#[bold]!#[nobold]#[fg=#ebdbb2] ,}'
apply window-status-format "${bell}#{?@host,#[fg=#83a598],}"
apply window-status-current-format '' '#fabd2f'

right=$(tmux show -gv status-right)
if [[ $right != *'@host'* ]]; then
  away='#{||:#{@host},#{==:#{pane_current_command},ssh}}'
  right=${right//'#bdae93'/"#{?$away,#83a598,#bdae93}"}
  right=${right/' #h '/" #{?@host,#{@host},#{?#{==:#{pane_current_command},ssh},ssh,#h}} "}
  tmux set -g status-right "$right"
fi
