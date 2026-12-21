#!/usr/bin/env bash
# tmux-bell: ring the bell in the tmux pane Claude Code runs in, when it stops and waits for Bram
# (hooks Stop and Notification). tmux marks the window with "!" in the bar unless it is the one
# on screen, and clears the mark when the window is visited (.tmux.conf). In a project shell on
# another machine (scripts/dev-attach.sh) the bell goes to its terminal, through ssh, to the laptop's
# tmux window. Elsewhere outside tmux: nothing.
if [ -n "${TMUX_PANE:-}" ]; then
  tty=$(tmux display-message -p -t "$TMUX_PANE" '#{pane_tty}' 2>/dev/null) || exit 0
elif [ -n "${DEV_ATTACH:-}" ]; then
  tty=/dev/tty
else
  exit 0
fi
{ [ -w "$tty" ] && printf '\a' >"$tty"; } 2>/dev/null
exit 0
