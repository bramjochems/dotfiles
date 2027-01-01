#!/usr/bin/env bash
set -euo pipefail

echo "📦 Installing OpenCode.ai (SST)..."

# Into ~/.local (bin: ~/.local/bin, already on PATH): a plain global install needs root when node comes
# from apt, and would leave root-owned files.
npm install -g --prefix "$HOME/.local" opencode-ai

echo "✅ OpenCode CLI installed. Version:"
"$HOME/.local/bin/opencode" --version
