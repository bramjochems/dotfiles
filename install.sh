#!/usr/bin/env bash
set -euo pipefail

# Configurable root (defaults to script dir)
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

link() {
  local src="$DOTFILES_DIR/$1"
  local dest="$2"

  if [[ -L "$dest" || ! -e "$dest" ]]; then
    ln -sfn "$src" "$dest"
    echo "✅ Linked $dest → $src"
  else
    echo "⚠️  Skipped $dest (already exists and is not a symlink)"
  fi
}

claude_settings_hook() {
  # Claude Code user settings: ~/.claude/settings.json is not kept in dotfiles (Claude Code writes to it),
  # so only make sure the SessionStart hook entry is there. Idempotent; other keys are left alone.
  claude_settings="$HOME/.claude/settings.json"
  status_hook='~/.claude/hooks/status-context.sh'
  if command -v jq >/dev/null; then
    [[ -s "$claude_settings" ]] || echo '{}' > "$claude_settings"
    if jq -e --arg c "$status_hook" \
        '[.hooks.SessionStart[]?.hooks[]?.command] | index($c)' "$claude_settings" >/dev/null; then
      echo "✅ Claude SessionStart hook already in $claude_settings"
    else
      tmp_settings="$(mktemp)"
      jq --arg c "$status_hook" \
        '.hooks.SessionStart += [{"matcher": "startup|clear", "hooks": [{"type": "command", "command": $c, "timeout": 5}]}]' \
        "$claude_settings" > "$tmp_settings" && cat "$tmp_settings" > "$claude_settings"
      rm -f "$tmp_settings"
      echo "✅ Added Claude SessionStart hook to $claude_settings"
    fi
    # tmux-bell.sh on Stop and Notification: marks the tmux window when Claude waits for Bram.
    bell_hook='~/.claude/hooks/tmux-bell.sh'
    for event in Stop Notification; do
      if ! jq -e --arg c "$bell_hook" --arg e "$event" \
          '[.hooks[$e][]?.hooks[]?.command] | index($c)' "$claude_settings" >/dev/null; then
        tmp_settings="$(mktemp)"
        jq --arg c "$bell_hook" --arg e "$event" \
          '.hooks[$e] += [{"hooks": [{"type": "command", "command": $c, "timeout": 5}]}]' \
          "$claude_settings" > "$tmp_settings" && cat "$tmp_settings" > "$claude_settings"
        rm -f "$tmp_settings"
        echo "✅ Added Claude $event hook (tmux bell) to $claude_settings"
      fi
    done
  else
    echo "⚠️  jq not found: Claude hooks not added to $claude_settings"
  fi
}

# --minimal: only the shared shell layer (servers: Proxmox hosts, VMs). Replaces an existing
# plain ~/.bashrc, keeping it as ~/.bashrc.pre-dotfiles. Installs no packages.
if [[ "${1:-}" == "--minimal" ]]; then
  mkdir -p "$HOME/.config"
  if [[ -e "$HOME/.bashrc" && ! -L "$HOME/.bashrc" ]]; then
    mv "$HOME/.bashrc" "$HOME/.bashrc.pre-dotfiles"
    echo "📦 Kept the old ~/.bashrc as ~/.bashrc.pre-dotfiles"
  fi
  link ".bashrc.minimal" "$HOME/.bashrc"
  link "shell" "$HOME/.config/shell"
  link ".config/dircolors" "$HOME/.config/dircolors"
  link ".editorconfig" "$HOME/.editorconfig"
  exit 0
fi

# --links: the full set of links (shell, tmux, git, nvim, Claude skills and hooks) without running the
# install scripts: for Debian dev boxes whose packages come from ~/homelab/ansible (tasks/dev-shell.yml).
# Like --minimal, keeps an existing plain ~/.bashrc as ~/.bashrc.pre-dotfiles.
LINKS_ONLY=false
if [[ "${1:-}" == "--links" ]]; then
  LINKS_ONLY=true
  if [[ -e "$HOME/.bashrc" && ! -L "$HOME/.bashrc" ]]; then
    mv "$HOME/.bashrc" "$HOME/.bashrc.pre-dotfiles"
    echo "📦 Kept the old ~/.bashrc as ~/.bashrc.pre-dotfiles"
  fi
fi

echo "🔗 Linking dotfiles..."
mkdir -p "$HOME/.local/bin"

# Bash and shell files
link ".bashrc" "$HOME/.bashrc"
link ".bash_aliases" "$HOME/.bash_aliases"
mkdir -p "$HOME/.config"
link "shell" "$HOME/.config/shell"
link ".bash_profile" "$HOME/.bash_profile"
link ".tmux.conf" "$HOME/.tmux.conf"
link ".editorconfig" "$HOME/.editorconfig"
link "./scripts/archive-project.sh" "$HOME/.local/bin/archive-project"
link "./scripts/move-project.sh" "$HOME/.local/bin/move-project"
link "./scripts/to-laptop.sh" "$HOME/.local/bin/to-laptop"
link "./scripts/wsl-backup.sh" "$HOME/.local/bin/wsl-backup"
link "./scripts/git-tidy-merged.py" "$HOME/.local/bin/git-tidy-merged"
link "./scripts/tmux-project.sh" "$HOME/.local/bin/tmux-project"
link "./scripts/tmux-notes.sh" "$HOME/.local/bin/tmux-notes"
link "./scripts/tmux-task.sh" "$HOME/.local/bin/tmux-task"
link "./scripts/tmux-remote.sh" "$HOME/.local/bin/tmux-remote"
link "./scripts/tmux-ssh.sh" "$HOME/.local/bin/tmux-ssh"
link "./scripts/claude-profile.sh" "$HOME/.local/bin/claude-profile"
link "./scripts/claude-private-sync.sh" "$HOME/.local/bin/claude-private-sync"
# ~/.gitconfig is a small file of this machine's own that includes the shared one. Not a link: tools that
# run `git config --global` (gh auth setup-git, git lfs install, editors) then write here, and never into
# this public repo.
gitconfig_stub() {
  local dest="$HOME/.gitconfig" shared="$DOTFILES_DIR/.gitconfig"
  if [[ -L "$dest" || ! -e "$dest" ]]; then
    rm -f "$dest"
    printf '%s\n' "# This machine's git settings. Shared ones: $shared (included first, so lines below win)." \
      "[include]" "	path = $shared" > "$dest"
    echo "✅ Wrote $dest (includes $shared)"
  elif ! grep -qF "path = $shared" "$dest"; then
    echo "⚠️  $dest exists and does not include $shared: add an [include] for it by hand"
  fi
}
gitconfig_stub
link ".gitignore_global" "$HOME/.gitignore_global"
link ".gitmessage" "$HOME/.gitmessage"

# Claude Code skills: each folder under claude/skills/ becomes ~/.claude/skills/<name>.
# Existing plain folders there (skills not kept in dotfiles) are left alone.
mkdir -p "$HOME/.claude/skills"
for skill in "$DOTFILES_DIR"/claude/skills/*/; do
  [[ -d "$skill" ]] || continue
  name="$(basename "$skill")"
  link "claude/skills/$name" "$HOME/.claude/skills/$name"
done
# Claude Code agents: each file under claude/agents/ becomes ~/.claude/agents/<name>.
mkdir -p "$HOME/.claude/agents"
for agent in "$DOTFILES_DIR"/claude/agents/*.md; do
  [ -f "$agent" ] || continue
  link "claude/agents/$(basename "$agent")" "$HOME/.claude/agents/$(basename "$agent")"
done
# Global CLAUDE.md and voice file: private, in their own repo, where that is cloned:
#   gh repo clone bramjochems/claude-private ~/claude-private
#   systemctl --user enable --now claude-private-sync.timer
if [[ -d "$HOME/claude-private" ]]; then
  for item in CLAUDE.md voice; do
    if [[ -L "$HOME/.claude/$item" || ! -e "$HOME/.claude/$item" ]]; then
      ln -sfn "$HOME/claude-private/$item" "$HOME/.claude/$item"
    else
      echo "⚠️  Skipped ~/.claude/$item (exists and is not a link)"
    fi
  done
fi
# Claude Code hooks: each script under claude/hooks/ becomes ~/.claude/hooks/<name>.
mkdir -p "$HOME/.claude/hooks"
for hook in "$DOTFILES_DIR"/claude/hooks/*; do
  [[ -f "$hook" ]] || continue
  link "claude/hooks/$(basename "$hook")" "$HOME/.claude/hooks/$(basename "$hook")"
done

# .config files and directories
mkdir -p "$HOME/.config"
link ".config/starship.toml" "$HOME/.config/starship.toml"
link ".config/dircolors" "$HOME/.config/dircolors"
link ".config/nvim" "$HOME/.config/nvim"
mkdir -p "$HOME/.config/systemd/user"
link ".config/systemd/user/wsl-backup.service" "$HOME/.config/systemd/user/wsl-backup.service"
link ".config/systemd/user/wsl-backup.timer" "$HOME/.config/systemd/user/wsl-backup.timer"
link ".config/systemd/user/claude-private-sync.service" "$HOME/.config/systemd/user/claude-private-sync.service"
link ".config/systemd/user/claude-private-sync.timer" "$HOME/.config/systemd/user/claude-private-sync.timer"
# WezTerm runs on Windows and reads its config from the Windows profile, before WSL is up, so a link
# into WSL won't do: copy windows/wezterm.lua there. Edit the copy in this repo, then run
# `install.sh --links` again (WezTerm reloads by itself). Skipped where there is no Windows (servers).
if command -v cmd.exe >/dev/null 2>&1; then
  win_home=$(wslpath "$(cd /mnt/c && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')" 2>/dev/null || true)
  if [[ -n "$win_home" && -d "$win_home" ]]; then
    mkdir -p "$win_home/.config/wezterm"
    if cmp -s "$DOTFILES_DIR/windows/wezterm.lua" "$win_home/.config/wezterm/wezterm.lua"; then
      echo "✅ WezTerm config up to date"
    else
      cp "$DOTFILES_DIR/windows/wezterm.lua" "$win_home/.config/wezterm/wezterm.lua"
      echo "✅ Copied windows/wezterm.lua → $win_home/.config/wezterm/wezterm.lua"
    fi
  fi
fi

# tmux plugins (theme, resurrect, continuum): tpm and the plugins listed in .tmux.conf. Without them
# the bar has no theme and the bell "!" has no format to go into.
if command -v tmux >/dev/null && command -v git >/dev/null; then
  if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
    git clone -q https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    echo "✅ Cloned tpm"
  fi
  "$HOME/.tmux/plugins/tpm/bin/install_plugins" >/dev/null && echo "✅ tmux plugins installed"
fi

# Enabling the timer is a manual step: it needs the restic password file
# (~/.config/restic-wsl/password, kept outside this repo) and an initialized
# repo first. Then: systemctl --user enable --now wsl-backup.timer

if $LINKS_ONLY; then
  claude_settings_hook
  echo
  echo "✅ Links done (no install scripts: --links)."
  exit 0
fi

echo
echo "🚀 Running install scripts..."

# Neovim install
if [[ -x "$DOTFILES_DIR/install/neovim.sh" ]]; then
  "$DOTFILES_DIR/install/neovim.sh"
else
  echo "⚠️  Neovim install script not found or not executable"
fi

# Lazygit install
if [[ -x "$DOTFILES_DIR/install/lazygit.sh" ]]; then
  "$DOTFILES_DIR/install/lazygit.sh"
else
  echo "⚠️  Lazygit install script not found or not executable"
fi

# APT setup
if [[ -x "$DOTFILES_DIR/install/apt.sh" ]]; then
  "$DOTFILES_DIR/install/apt.sh"
fi

# nvm + node (before the steps that use npm). Each step runs as its own process, so put nvm's node on
# PATH here for the steps that follow.
if [[ -x "$DOTFILES_DIR/install/nvm.sh" ]]; then
  "$DOTFILES_DIR/install/nvm.sh"
  nvm_bin="$(bash -c '. "$HOME/.nvm/nvm.sh" --no-use >/dev/null 2>&1 && dirname "$(nvm which default)"' 2>/dev/null || true)"
  [[ -d "$nvm_bin" ]] && export PATH="$nvm_bin:$PATH"
else
  echo "⚠️  nvm install script not found or not executable"
fi

# Azure Functions Core Tools install
if [[ -x "$DOTFILES_DIR/install/azure-functions-core-tools.sh" ]]; then
  "$DOTFILES_DIR/install/azure-functions-core-tools.sh"
else
  echo "⚠️  Azure Functions Core Tools install script not found or not executable"
fi

# Google Cloud CLI install
if [[ -x "$DOTFILES_DIR/install/google-cloud-cli.sh" ]]; then
  "$DOTFILES_DIR/install/google-cloud-cli.sh"
else
  echo "⚠️  Google Cloud CLI install script not found or not executable"
fi

# AWS CLI install
if [[ -x "$DOTFILES_DIR/install/aws-cli.sh" ]]; then
  "$DOTFILES_DIR/install/aws-cli.sh"
else
  echo "⚠️  AWS CLI install script not found or not executable"
fi

# GitHub CLI install
if [[ -x "$DOTFILES_DIR/install/github-cli.sh" ]]; then
  "$DOTFILES_DIR/install/github-cli.sh"
else
  echo "⚠️  GitHub CLI install script not found or not executable"
fi

# PowerShell 7 + Exchange Online module (M365 admin)
if [[ -x "$DOTFILES_DIR/install/powershell.sh" ]]; then
  "$DOTFILES_DIR/install/powershell.sh"
else
  echo "⚠️  PowerShell install script not found or not executable"
fi

# Claude Code install
if [[ -x "$DOTFILES_DIR/install/claude-code.sh" ]]; then
  "$DOTFILES_DIR/install/claude-code.sh"
else
  echo "⚠️  Claude Code install script not found or not executable"
fi

claude_settings_hook

# Codex CLI install
if [[ -x "$DOTFILES_DIR/install/codex-cli.sh" ]]; then
  "$DOTFILES_DIR/install/codex-cli.sh"
else
  echo "⚠️  Codex CLI install script not found or not executable"
fi

# OpenCode.ai (SST) install
if [[ -x "$DOTFILES_DIR/install/opencode-ai.sh" ]]; then
  "$DOTFILES_DIR/install/opencode-ai.sh"
else
  echo "⚠️  OpenCode.ai (SST) install script not found or not executable"
fi

# Rust install
if [[ -x "$DOTFILES_DIR/install/rust.sh" ]]; then
  "$DOTFILES_DIR/install/rust.sh"
else
  echo "⚠️  Rust install script not found or not executable"
fi

# LaTeX (texlive-full is several GB; used by pandoc md -> pdf/docx scripts)
if [[ -x "$DOTFILES_DIR/install/latex.sh" ]]; then
  "$DOTFILES_DIR/install/latex.sh"
else
  echo "⚠️  LaTeX install script not found or not executable"
fi

# Add more install scripts below
# "$DOTFILES_DIR/install/neovim.sh"
# "$DOTFILES_DIR/install/tmux.sh"

echo
echo "✅ Dotfiles setup complete."
