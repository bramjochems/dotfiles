#!/usr/bin/env bash
# Colour the tmux bar by where this tmux runs, so one glance says which machine you type on:
#   laptop  (WSL)                          theme as is
#   home    (an address in 192.168.1.0/24, also when reached over Tailscale)   blue bar, host name
#   outside (anything else)                red bar, host name
# Set once when tmux loads its config on that machine (.tmux.conf), so nothing has to change when an
# ssh connection drops: you land back in the laptop's tmux, which has its own colour.
# `tmux-zone.sh --print` only prints the zone.
if grep -qi microsoft /proc/version 2>/dev/null; then
  zone=laptop
elif hostname -I 2>/dev/null | tr ' ' '\n' | grep -q '^192\.168\.1\.'; then
  zone=home
else
  zone=outside
fi
[ "${1:-}" = --print ] && { echo "$zone"; exit 0; }

case $zone in
  laptop) exit 0 ;;
  home) bg=colour24 ;;
  outside) bg=colour88 ;;
esac
tmux set -g status-style "bg=$bg,fg=colour255"
tmux set -g status-left "#[bg=$bg,fg=colour255,bold] #H #[default] "
tmux set -g status-left-length 30
