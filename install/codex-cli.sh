#!/usr/bin/env bash
set -euo pipefail

echo "📦 Installing Codex CLI..."

# Into ~/.local (bin: ~/.local/bin, already on PATH): a plain global install needs root when node comes
# from apt, and would leave root-owned files.
npm install -g --prefix "$HOME/.local" @openai/codex

echo "✅ Codex CLI installed. Version:"
"$HOME/.local/bin/codex" --version
