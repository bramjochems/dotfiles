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
HISTSIZE=1000
HISTFILESIZE=2000
HISTTIMEFORMAT='%F %T '
shopt -s histappend
shopt -s checkwinsize

# Enable lesspipe for better file preview
command -v lesspipe &>/dev/null && eval "$(SHELL=/bin/sh lesspipe)"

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

# Starship prompt, where installed
command -v starship &>/dev/null && eval "$(starship init bash)"
