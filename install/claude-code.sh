#!/usr/bin/env bash
set -euo pipefail

# Claude Code through Anthropic's own installer: it lands in ~/.local/share/claude with ~/.local/bin/claude,
# needs no node or sudo, and updates itself. Not `npm install -g claude-code`: that npm name is only a
# pointer to @anthropic-ai/claude-code and installs no `claude`, and a global npm install needs root when
# node comes from apt.
echo "📦 Installing Claude Code..."

if [[ -x "$HOME/.local/bin/claude" ]]; then
  echo "✅ Claude Code already installed (it updates itself)"
else
  curl -fsSL https://claude.ai/install.sh | bash
fi

echo "✅ Claude Code installed. Version:"
"$HOME/.local/bin/claude" --version
