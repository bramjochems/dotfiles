# ~/.bashrc: executed by bash(1) for non-login shells

# Exit early if not an interactive shell
case $- in
*i*) ;;
*) return ;;
esac

# Shared shell layer (also on servers): prompt, history, colors, common aliases, completion.
. "$HOME/.config/shell/common.bash"

# tmux and ssh don't pass this on; WezTerm and tmux (Tc) do show 24-bit colour, so tell programs.
case "$TERM" in *256color*) export COLORTERM=truecolor ;; esac

# Workstation aliases
[ -f "$HOME/.bash_aliases" ] && . "$HOME/.bash_aliases"

# Reuse persistent ssh-agent
SSH_ENV="$HOME/.ssh/agent.env"
start_agent() {
  (
    umask 077
    mkdir -p "$HOME/.ssh" # a new machine has no ~/.ssh yet: without it every shell complains about agent.env
    ssh-agent >"$SSH_ENV"
  )
  . "$SSH_ENV" >/dev/null
}
if [ -f "$SSH_ENV" ]; then
  . "$SSH_ENV" >/dev/null
  ps -p "$SSH_AGENT_PID" &>/dev/null || start_agent
else
  start_agent
fi

# PATH entries (prepend for priority)
[ -d "/opt/nvim-linux-x86_64/bin" ] && export PATH="/opt/nvim-linux-x86_64/bin:$PATH"
[ -d "$HOME/.cargo/bin" ] && export PATH="$HOME/.cargo/bin:$PATH"

# pyenv setup (only if installed)
if command -v pyenv &>/dev/null; then
  export PATH="$HOME/.pyenv/bin:$PATH"
  eval "$(pyenv init --path)"
  eval "$(pyenv init -)"
  eval "$(pyenv virtualenv-init -)"
fi

# nvm setup
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# Auto-start tmux if available and not already inside tmux. Not in an ssh login: that is either a
# direct look at a machine (plain shell) or the laptop's prefix g, which attaches tmux itself, so a
# tmux never starts inside another one (flat tmux, .tmux.conf).
if command -v tmux &>/dev/null && [ -z "$TMUX" ] && [ -z "${SSH_CONNECTION:-}" ]; then
  tmux attach -t default || tmux new -s default
fi

[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"   # only where install/rust.sh ran

# On WSL, open links in the Windows browser (xdg-open, az login, gh).
[ -e /mnt/c/Windows/System32/rundll32.exe ] && export BROWSER="$HOME/.local/bin/win-browser"

# Profiles per project tree.
# Azure CLI (and AWS): Medi-Invest and RAWC each keep their own logins and default subscription, so
# `az login` for one never changes the other. Anywhere else az uses ~/.azure. Claude Code sessions get
# the same through "env" in each project's .claude/settings.local.json.
# Claude Code account: projects/rawc uses the RAWC claude.ai account (~/.claude-rawc, made by
# claude-profile; it shares CLAUDE.md, settings and own skills with ~/.claude, not memory). This one must come from the
# shell: CLAUDE_CONFIG_DIR cannot be set in a project's settings.
_profiles_for_dir() {
  local s=$? # runs before the prompt: hand the last command's exit code on to starship
  case "$PWD/" in
    "$HOME"/projects/medi-invest/* | "$HOME"/projects/comfi/*)
      export AZURE_CONFIG_DIR="$HOME/.azure-medi-invest"
      export AWS_PROFILE=medi-invest ;;
    "$HOME"/projects/rawc/stocktimal/* | "$HOME"/projects/rawc/stocktimal-*/*)
      export AZURE_CONFIG_DIR="$HOME/.azure-rawc"
      export AWS_PROFILE=stocktimal ;;
    "$HOME"/projects/rawc/* | "$HOME"/projects/project-starter/*)
      export AZURE_CONFIG_DIR="$HOME/.azure-rawc"
      export AWS_PROFILE=rawc ;;
    *)
      # Only undo what this function set; a value set by hand elsewhere is left alone.
      case "${AZURE_CONFIG_DIR:-}" in
        "$HOME/.azure-medi-invest" | "$HOME/.azure-rawc") unset AZURE_CONFIG_DIR ;;
      esac
      case "${AWS_PROFILE:-}" in
        medi-invest | stocktimal | rawc) unset AWS_PROFILE ;;
      esac ;;
  esac
  case "$PWD/" in
    "$HOME"/projects/rawc/*) export CLAUDE_CONFIG_DIR="$HOME/.claude-rawc" ;;
    *) [ "${CLAUDE_CONFIG_DIR:-}" = "$HOME/.claude-rawc" ] && unset CLAUDE_CONFIG_DIR ;;
  esac
  return $s
}
PROMPT_COMMAND="_profiles_for_dir${PROMPT_COMMAND:+;$PROMPT_COMMAND}"

# Reminders to use fzf keys, the project picker and the notes popup until they are a habit
# (habits.bash). Placed after the tmux attach above, so they show inside tmux.
[ -f "$HOME/.config/shell/habits.bash" ] && . "$HOME/.config/shell/habits.bash"
