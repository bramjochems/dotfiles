# Shell layer shared by every machine Bram logs into: laptop (WSL), Proxmox hosts, VMs.
# Sourced by ~/.bashrc (workstation) and ~/.bashrc.minimal (servers). Nothing here may assume
# workstation tools: guard every optional command with `command -v`.

bind 'set enable-bracketed-paste on'

# Prompt color support
case "$TERM" in
xterm-color | *-256color) color_prompt=yes ;;
esac
force_color_prompt=yes
if [ -n "$force_color_prompt" ]; then
  if command -v tput &>/dev/null && tput setaf 1 &>/dev/null; then
    color_prompt=yes
  else
    color_prompt=
  fi
fi

# Load dircolors if available
[ -f "$HOME/.config/dircolors/current" ] && eval "$(dircolors "$HOME/.config/dircolors/current")"

# History settings
export HISTCONTROL=ignoreboth:erasedups
HISTSIZE=5000
HISTFILESIZE=10000 # lines; with timestamps each command takes two, so ~5000 commands
HISTTIMEFORMAT='%F %T '
shopt -s histappend
# Save each command as soon as it runs, so tmux panes add to the file instead of the last one to
# close overwriting the rest. Keeps $? intact for the prompt.
_hist_save() {
  local s=$?
  history -a
  return $s
}
PROMPT_COMMAND="_hist_save${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
shopt -s checkwinsize

# Enable lesspipe for better file preview
command -v lesspipe &>/dev/null && eval "$(SHELL=/bin/sh lesspipe)"

# fzf keys, where fzf is installed: Ctrl-R fuzzy history, Ctrl-T fuzzy file path.
# fzf's Alt-C (fuzzy cd) is turned back into bash's own capitalize-word: not wanted for now.
if [ -f /usr/share/doc/fzf/examples/key-bindings.bash ]; then
  . /usr/share/doc/fzf/examples/key-bindings.bash
  bind -m emacs-standard '"\ec": capitalize-word'
fi

# Aliases for every machine
. "$HOME/.config/shell/aliases.bash"

# Bash completion
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

# Editor for git, Claude Code (Ctrl+G) and anything else that asks: nvim where installed, else vi.
# Without this, tools pick their own; in WSL that can be VS Code, which first downloads its server.
if command -v nvim &>/dev/null; then export EDITOR=nvim; else export EDITOR=vi; fi
export VISUAL="$EDITOR"

# Starship prompt, where installed
command -v starship &>/dev/null && eval "$(starship init bash)"

# In tmux, or in a project shell that a laptop tmux window shows (scripts/dev-attach.sh): ring the bell when a command that ran 10 seconds or longer finishes. tmux then marks the
# window with "!" in the bar unless it is the one on screen (.tmux.conf). Uses starship's timing.
_bell_when_done() {
  local s=$?
  ((${STARSHIP_DURATION:-0} >= 10000)) && printf '\a'
  STARSHIP_DURATION=0
  return $s
}
[ -n "${TMUX:-}${DEV_ATTACH:-}" ] && command -v starship &>/dev/null &&
  PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND;}_bell_when_done"
