#!/usr/bin/env bash
# For the laptop's tmux bar: show "desk-dev!" in red when a window in desk-dev's tmux has rung its bell
# (Claude Code waits, or a long command finished), which you cannot see while you are in the laptop's
# tmux. Asks over ssh at most every 20 s (the bar refreshes every 5); prints nothing when the box is
# unreachable. Usage in .tmux.conf: #(~/dotfiles/scripts/tmux-remote-bell.sh desk-dev)
host=${1:-desk-dev}
cache="${XDG_RUNTIME_DIR:-/tmp}/tmux-remote-bell-$host"
if [ -f "$cache" ] && [ $(($(date +%s) - $(stat -c %Y "$cache"))) -lt 20 ]; then
  cat "$cache"
  exit 0
fi
touch "$cache" # claim this round, so the next refreshes don't start a second ssh
n=$(ssh -o BatchMode=yes -o ConnectTimeout=3 "$host" \
  "tmux list-windows -a -F '#{window_bell_flag}' 2>/dev/null" 2>/dev/null | grep -c '^1')
out=""
[ "${n:-0}" -gt 0 ] && out="#[fg=#fb4934,bold]$host!#[default] "
printf '%s' "$out" >"$cache"
printf '%s' "$out"
