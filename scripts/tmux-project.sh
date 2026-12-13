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
set -euo pipefail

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

if [ $# -gt 0 ]; then
  pick=${1#"$HOME"/}
else
  pick=$({ tac "$recent"; candidates; } | awk 'NF && !seen[$0]++' |
    while read -r d; do [ -d "$HOME/$d" ] && echo "$d"; done |
    fzf --prompt='project> ' --reverse --no-multi) || exit 0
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
