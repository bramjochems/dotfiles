#!/usr/bin/env bash
# tmux-remote: what runs in a laptop tmux window that works on a project on another machine.
# Connects and attaches that project's persistent shell there (scripts/dev-attach.sh). When the
# connection drops (lid shut, network change) it reconnects by itself; nothing over there is lost.
# The window closes when the shell over there exits (`exit`). Opened by tmux-project for host:folder.
#
#   tmux-remote desk-dev projects/meta/overview
#
# DEV_TRANSPORT=mosh: mosh instead of ssh (to try; needs mosh on both ends). mosh rides out a lost
# connection by itself, but sends only the latest screen, so fast output skips the laptop's scrollback.
host=${1:?usage: tmux-remote <host> <folder under ~>}
rel=${2:?usage: tmux-remote <host> <folder under ~>}
while :; do
  if [ "${DEV_TRANSPORT:-ssh}" = mosh ]; then
    mosh "$host" -- dotfiles/scripts/dev-attach.sh "$rel"
    rc=$?
  else
    ssh -t -o ServerAliveInterval=10 -o ServerAliveCountMax=3 "$host" "dotfiles/scripts/dev-attach.sh '$rel'"
    rc=$?
  fi
  [ "$rc" -eq 0 ] && exit 0 # the shell over there ended
  if [ "$rc" -ne 255 ]; then # not a connection problem: show it, then close
    printf '\r\n[tmux-remote] stopped (exit %s); press a key ' "$rc"
    read -rn1
    exit "$rc"
  fi
  printf '\r\n[tmux-remote] connection to %s lost; reconnecting in 3 s (Ctrl-C stops)\r\n' "$host"
  sleep 3
done
