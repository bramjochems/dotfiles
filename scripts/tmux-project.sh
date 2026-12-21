#!/usr/bin/env bash
# tmux-project: fuzzy-pick a project and jump to its tmux window, opening one there if none exists.
#
#   Ctrl-A f        in a popup (.tmux.conf)
#   p [folder]      from the shell (shell/habits.bash); outside tmux it prints the folder to cd to
#
# Projects: ~/homelab, ~/dotfiles, ~/projects/<group> and ~/projects/<group>/<folder>, plus every git
# repo below ~/projects at any depth (medi-invest/tools/<repo>). A repo's own subfolders are not
# listed, so a repo directly under ~/projects (project-starter) counts as a project, not a group.
# The ones picked most recently come first. A window belongs to a project when it was opened
# here (@project), or when its active pane sits in the project folder.
#
# Remote projects: the same list from each host in TMUX_PROJECT_HOSTS (default desk-dev), shown as
# desk-dev:projects/... and opened as a window here that connects there (tmux-remote), with its name
# in blue (tmux-bell-mark.sh). Each host's list is cached and refreshed in the background on every
# pick, so the popup never waits for the network; a new project over there shows from the next pick.
#   tmux-project --list    this machine's projects (what the other side asks for)
set -euo pipefail
hosts=${TMUX_PROJECT_HOSTS-desk-dev}

state="$HOME/.local/state/tmux-project"
mkdir -p "$state" "$HOME/.local/state/habits"
recent="$state/recent"
touch "$recent"

candidates() {
  printf '%s\n' homelab dotfiles
  # Every group (~/projects/<group>) and its folders, plus every git repo below ~/projects at any
  # depth. The search stops at a repo, so a repo's own subfolders (project-starter/backend) never show.
  find "$HOME/projects" -mindepth 1 -maxdepth 6 \( -name '.*' -o -name node_modules \) -prune -o \
    -type d \( -exec test -e '{}/.git' \; -print -prune -o -path "$HOME/projects/*/*/*" -o -print \) \
    2>/dev/null | sed "s|^$HOME/||" | sort
}

if [ "${1:-}" = --list ]; then
  candidates | while read -r d; do [ -d "$HOME/$d" ] && echo "$d"; done
  exit 0
fi

remote_candidates() {
  local h
  for h in $hosts; do
    [ -f "$state/remote-$h" ] && sed "s|^|$h:|" "$state/remote-$h"
    # refresh for next time, detached so the popup does not wait for it
    (ssh -o BatchMode=yes -o ConnectTimeout=3 "$h" 'dotfiles/scripts/tmux-project.sh --list' \
      >"$state/remote-$h.tmp" 2>/dev/null && [ -s "$state/remote-$h.tmp" ] &&
      mv "$state/remote-$h.tmp" "$state/remote-$h") </dev/null >/dev/null 2>&1 &
  done
}

if [ $# -gt 0 ]; then
  pick=${1#"$HOME"/}
else
  remotes=$(remote_candidates)
  pick=$({ tac "$recent"; candidates; } | awk 'NF && !seen[$0]++' |
    while read -r d; do
      case $d in
        *:*) grep -qxF "$d" <<<"$remotes" && echo "$d" ;;
        *) [ -d "$HOME/$d" ] && echo "$d" ;;
      esac
    done | { cat; printf '%s\n' "$remotes"; } | awk 'NF && !seen[$0]++' |
    fzf --prompt='project> ' --reverse --no-multi) || exit 0
fi

# host:folder is a project on another machine: a window here that connects there.
if [[ $pick == *:* ]]; then
  host=${pick%%:*} rel=${pick#*:}
  echo "$pick" >>"$recent"
  tail -n 200 "$recent" >"$recent.tmp" && mv "$recent.tmp" "$recent"
  date +%F >>"$HOME/.local/state/habits/picker"
  [ -n "${TMUX:-}" ] || exec tmux-remote "$host" "$rel"
  win=$(tmux list-windows -F "#{window_id}	#{@project}" | awk -F'\t' -v p="$pick" '$2 == p { print $1; exit }')
  if [ -n "$win" ]; then
    tmux select-window -t "$win"
  else
    win=$(tmux new-window -P -F '#{window_id}' -n "$(basename "$rel")" "$HOME/.local/bin/tmux-remote $host $rel")
    tmux set-option -w -t "$win" @project "$pick" \; set-option -w -t "$win" @host "$host"
  fi
  exit 0
fi

dir="$HOME/$pick"
[ -d "$dir" ] || { echo "tmux-project: no folder $dir" >&2; exit 1; }

echo "$pick" >>"$recent"
tail -n 200 "$recent" >"$recent.tmp" && mv "$recent.tmp" "$recent"
date +%F >>"$HOME/.local/state/habits/picker"

if [ -z "${TMUX:-}" ]; then
  echo "$dir"
  exit 0
fi

win=$(tmux list-windows -F "#{window_id}	#{@project}	#{pane_current_path}" |
  awk -F'\t' -v d="$dir" '$2 == d || ($2 == "" && $3 == d) { print $1; exit }')
if [ -n "$win" ]; then
  tmux select-window -t "$win"
else
  win=$(tmux new-window -P -F '#{window_id}' -c "$dir" -n "$(basename "$dir")")
  tmux set-option -w -t "$win" @project "$dir"
fi
