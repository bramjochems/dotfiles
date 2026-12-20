#!/usr/bin/env bash
# tmux-bell: ring the bell in the tmux pane Claude Code runs in, when it stops and waits for Bram
# (hooks Stop and Notification). tmux marks the window with "!" in the bar unless it is the one
# on screen, and clears the mark when the window is visited (.tmux.conf). Outside tmux: nothing.
[ -n "${TMUX_PANE:-}" ] || exit 0
tty=$(tmux display-message -p -t "$TMUX_PANE" '#{pane_tty}' 2>/dev/null) || exit 0
[ -w "$tty" ] && printf '\a' >"$tty"
exit 0
