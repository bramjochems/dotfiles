#!/usr/bin/env bash
# tmux-ssh: pick a machine from ~/.ssh/config and open a new tmux window with an ssh to it, for a
# quick look (soyo-docker, server-chuwi, ...). Plain ssh: the window closes when you log out, and
# nothing keeps running over there (for persistent work on desk-dev use Ctrl-A f, desk-dev:...).
# Name in blue like every window on another machine (@host, tmux-bell-mark.sh). Most recent first.
#
#   Ctrl-A h        in a popup (.tmux.conf)
set -euo pipefail
state="$HOME/.local/state/tmux-ssh"
mkdir -p "$state"
recent="$state/recent"
touch "$recent"

hosts() { # Host names in ~/.ssh/config, without patterns (*, ?, !)
  awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) if ($i !~ /[*?!]/) print $i }' "$HOME/.ssh/config"
}
all=$(hosts)
rc=0
out=$({ tac "$recent" | grep -xF -f <(printf '%s\n' "$all") || true; printf '%s\n' "$all"; } |
  awk 'NF && !seen[$0]++' | fzf --prompt='ssh> ' --reverse --no-multi --print-query) || rc=$?
case $rc in
  0) host=$(tail -n1 <<<"$out") ;;   # picked from the list
  1) host=$(head -n1 <<<"$out") ;;   # typed a name that is not in the list, Enter
  *) exit 0 ;;                       # Esc
esac
[ -n "$host" ] || exit 0

echo "$host" >>"$recent"
mkdir -p "$HOME/.local/state/habits" && date +%F >>"$HOME/.local/state/habits/ssh" # habit count (shell/habits.bash)
tail -n 100 "$recent" >"$recent.tmp" && mv "$recent.tmp" "$recent"
win=$(tmux new-window -P -F '#{window_id}' -n "$host" \
  "ssh $host || { printf '\\n[ssh to %s ended with an error; press a key] ' $host; read -rn1; }")
tmux set-option -w -t "$win" @host "$host"
