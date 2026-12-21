# Habit reminders: short, dim hints to use a few tools until they stick. Workstation only.
#
# Each tool counts its own uses (one line per use in ~/.local/state/habits/<name>). A habit is
# "made" at HABIT_GOAL uses; from then on it is never mentioned again.
#   - First shell of the day: one line with the habits still open and their counts.
#   - In the moment: a hint when you do something the tool does faster (at most every 30 min each).
# `habits` shows the counts; `habits off` silences all of it, `habits on` brings it back.

HABIT_DIR="$HOME/.local/state/habits"
HABIT_GOAL=15
mkdir -p "$HABIT_DIR"

declare -A HABIT_LABEL=(
  [ctrl-r]="Ctrl-R fuzzy history"
  [ctrl-t]="Ctrl-T file path"
  [picker]="Ctrl-A f (or p) project"
  [notes]="Ctrl-A n notes"
  [task]="Ctrl-A t task for cos"
  [ssh]="Ctrl-A h ssh in a window"
)
HABIT_ORDER=(ctrl-r ctrl-t picker notes task ssh)

_habit_count() { if [ -f "$HABIT_DIR/$1" ]; then wc -l <"$HABIT_DIR/$1"; else echo 0; fi; }
habit_used() { date +%F >>"$HABIT_DIR/$1"; }
_habit_open() { [ ! -f "$HABIT_DIR/off" ] && [ "$(_habit_count "$1")" -lt "$HABIT_GOAL" ]; }

# Hint $2 for habit $1, unless the habit is made or was hinted in the last 30 minutes.
_habit_say() {
  _habit_open "$1" || return 0
  local stamp="$HABIT_DIR/.hinted-$1" now
  now=$(date +%s)
  [ -f "$stamp" ] && [ $((now - $(<"$stamp"))) -lt 1800 ] && return 0
  echo "$now" >"$stamp"
  printf '\e[2m💡 %s\e[0m\n' "$2"
}

habits() {
  case "${1:-}" in
    off) touch "$HABIT_DIR/off" && echo "habit reminders off" ;;
    on) rm -f "$HABIT_DIR/off" && echo "habit reminders on" ;;
    *)
      local h
      for h in "${HABIT_ORDER[@]}"; do
        printf '%-26s %3s/%s\n' "${HABIT_LABEL[$h]}" "$(_habit_count "$h")" "$HABIT_GOAL"
      done
      [ -f "$HABIT_DIR/off" ] && echo "(reminders are off: habits on)"
      ;;
  esac
}

# Count uses of the fzf keys by wrapping the functions their bindings call.
_habit_wrap() {
  declare -F "$1" >/dev/null || return 0
  eval "$(declare -f "$1" | sed "1s/^$1 /_habit_orig$1 /")"
  eval "$1() { habit_used $2; _habit_orig$1 \"\$@\"; }"
}
_habit_wrap __fzf_history__ ctrl-r
_habit_wrap __fzf_select__ ctrl-t

# The project picker from the shell: `p` (tmux-project; outside tmux it just cds).
p() {
  if [ -n "${TMUX:-}" ]; then
    tmux-project "$@"
  else
    local d
    d=$(tmux-project "$@") && [ -n "$d" ] && cd "$d"
  fi
}

_habit_daily() {
  [ -f "$HABIT_DIR/off" ] && return 0
  local today h line=""
  today=$(date +%F)
  [ "$(cat "$HABIT_DIR/.daily" 2>/dev/null)" = "$today" ] && return 0
  echo "$today" >"$HABIT_DIR/.daily"
  for h in "${HABIT_ORDER[@]}"; do
    _habit_open "$h" && line+="  ·  ${HABIT_LABEL[$h]} $(_habit_count "$h")/$HABIT_GOAL"
  done
  [ -n "$line" ] && printf '\e[2mhabits:%s\e[0m\n' "${line#  ·}"
  return 0
}

# Is $PWD one of the folders the project picker offers?
_habit_in_project() {
  case "${PWD#"$HOME"/}" in
    homelab | dotfiles) return 0 ;;
    projects/*/*/*) [ -e .git ] && return 0 ;; # deeper: only a git repo (medi-invest/tools/dmarc)
    projects/*) return 0 ;;
  esac
  return 1
}

_habit_last=$(HISTTIMEFORMAT='' history 1 | sed 's/^ *[0-9]* *//')
_habit_prompt() {
  local s=$? last
  last=$(HISTTIMEFORMAT='' history 1 | sed 's/^ *[0-9]* *//')
  # Nothing new (empty Enter), or the previous command again (up-arrow): no hint.
  [ "$last" = "$_habit_last" ] && return $s
  _habit_last=$last
  case "$last" in
    cd | "cd "*)
      _habit_in_project && _habit_say picker "Ctrl-A f (or type p) jumps straight to a project's window"
      ;;
    *cos/inbox.md*)
      _habit_say task "Ctrl-A t drops a one-line task in the cos inbox from any window"
      ;;
    ssh | "ssh "*)
      _habit_say ssh "Ctrl-A h opens an ssh to any machine in a window of its own (pick from ~/.ssh/config)"
      ;;
    history*)
      _habit_say ctrl-r "Ctrl-R searches your history as you type"
      ;;
    *)
      # A path two folders deep or more, typed by hand: Ctrl-T would have picked it.
      if [[ " $last" =~ \ [^-/~\ ][^\ ]*/[^\ ]+/[^\ ]+ ]]; then
        _habit_say ctrl-t "Ctrl-T picks a file path for you: type a few letters of its name"
      fi
      # A long command typed again: Ctrl-R would have found it.
      if [ "${#last}" -ge 25 ] && [ "$(grep -cFx -- "$last" "$HISTFILE" 2>/dev/null)" -ge 2 ]; then
        _habit_say ctrl-r "Ctrl-R would have found that one: type a few letters of it"
      fi
      ;;
  esac
  return $s
}
PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND;}_habit_prompt"

_habit_daily
