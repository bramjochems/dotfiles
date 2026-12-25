#!/usr/bin/env bash
# tmux-split: split the pane, staying on the machine it shows. The one tmux runs on the laptop (flat tmux,
# .tmux.conf), so a plain split always lands on the laptop; this looks at what the pane is connected to:
#   a project on another machine (tmux-remote, Ctrl-A f)   a shell there, in the folder that project's shell is in
#   ssh to a machine (Ctrl-A h, or `ssh <name>` typed)     a new ssh to it
#   anything else                                          a local split in the same folder, as before
# A side pane is for a quick look or command: it ends with the connection, unlike the project's own shell.
# For a laptop pane next to a remote one: Ctrl-A % (beside) or Ctrl-A " (below), tmux's own keys.
#
#   tmux-split.sh -h|-v <pane id>        from the key bindings
#   tmux-split.sh --shell <host> [folder under ~]   what runs in such a side pane
set -uo pipefail

if [ "${1:-}" = --shell ]; then
  host=$2 rel=${3:-}
  if [ -n "$rel" ]; then
    # The project's shell (dev-attach.sh) carries DEV_ATTACH=<folder>; its parent is dtach.
    remote="rel=$(printf %q "$rel")"'; d="$HOME/$rel"
      for p in $(pgrep -u "$(id -u)" -x bash); do
        [ "$(ps -o comm= -p "$(ps -o ppid= -p "$p" | tr -d " ")" 2>/dev/null)" = dtach ] || continue
        tr "\0" "\n" 2>/dev/null <"/proc/$p/environ" | grep -qxF "DEV_ATTACH=$rel" || continue
        d=$(readlink "/proc/$p/cwd"); break
      done
      cd "$d" 2>/dev/null || cd; exec bash -i'
    ssh -t "$host" "$remote"
  else
    ssh "$host"
  fi
  rc=$?
  if [ "$rc" -eq 255 ]; then # connection trouble: leave the message readable
    printf '\r\n[connection to %s ended; press a key] ' "$host"
    read -rn1
  fi
  exit 0
fi

dir=${1:?usage: tmux-split.sh -h|-v <pane id>} pane=${2:?usage: tmux-split.sh -h|-v <pane id>}
start=$(tmux display -p -t "$pane" '#{pane_start_command}')
start=${start#\"} start=${start%\"}
host='' rel=''
if [[ $start =~ (tmux-remote|tmux-split\.sh\ --shell)\ ([^\ ]+)(\ ([^\ ]+))?$ ]]; then
  host=${BASH_REMATCH[2]} rel=${BASH_REMATCH[4]:-}
elif [[ $start =~ ^ssh\ ([A-Za-z0-9._@-]+)\ \|\| ]]; then # scripts/tmux-ssh.sh
  host=${BASH_REMATCH[1]}
elif [ "$(tmux display -p -t "$pane" '#{pane_current_command}')" = ssh ]; then
  # Typed by hand: only the bare form, so `ssh host some-command` is never run twice.
  args=$(ps -o args= -t "$(tmux display -p -t "$pane" '#{pane_tty}')" | grep -E '^ssh ' | tail -n1)
  [[ $args =~ ^ssh\ ([A-Za-z0-9._@][A-Za-z0-9._@-]*)$ ]] && host=${BASH_REMATCH[1]}
fi

# @host on the new pane (empty = laptop) wins from the window's: the bar shows it (tmux-bell-mark.sh).
if [ -n "$host" ]; then
  new=$(tmux split-window "$dir" -t "$pane" -P -F '#{pane_id}' "$HOME/dotfiles/scripts/tmux-split.sh --shell $host${rel:+ $rel}")
else
  new=$(tmux split-window "$dir" -t "$pane" -P -F '#{pane_id}' -c "$(tmux display -p -t "$pane" '#{pane_current_path}')")
fi
tmux set-option -p -t "$new" @host "$host"
