#!/usr/bin/env bash
# claude-profile: make (or repair) a second Claude Code config dir, ~/.claude-<name>, for another
# claude.ai account. It gets its own login (.credentials.json, .claude.json); everything that is
# "how Bram works" links back to ~/.claude, so both accounts share it:
#   CLAUDE.md, agents, commands, hooks, settings, keybindings, voice, and each of his own skills.
# Kept per account, because it holds one company's data or comes from that account:
#   projects (per-project memory and session transcripts), history.jsonl (prompt history), plans, plugins,
#   skills/synced, and runtime state (sessions, jobs, caches, telemetry).
#
#   claude-profile rawc      then: cd into a rawc project, run claude, /login with that account
#
# Which folders use which profile: _profiles_for_dir in ~/.bashrc (sets CLAUDE_CONFIG_DIR).
set -euo pipefail

name="${1:?usage: claude-profile <name>}"
main="$HOME/.claude"
dir="$HOME/.claude-$name"
shared=(CLAUDE.md agents commands hooks settings.json keybindings.json voice)
separate=(projects history.jsonl plans plugins skills)

mkdir -p "$dir"
chmod 700 "$dir"
# Earlier versions linked these too; drop such a link (never a real file or folder).
for item in "${separate[@]}"; do
  if [ -L "$dir/$item" ]; then
    rm "$dir/$item"
    echo "unlinked $dir/$item: now separate for this account" >&2
  fi
done
mkdir -p "$dir/skills"
for skill in "$main"/skills/*/; do
  skill="$(basename "$skill")"
  [ "$skill" = synced ] || shared+=("skills/$skill")
done
for item in "${shared[@]}"; do
  [ -e "$main/$item" ] || continue
  if [ -e "$dir/$item" ] && [ ! -L "$dir/$item" ]; then
    echo "skip $dir/$item: exists and is not a link (move it away to share $main/$item)" >&2
    continue
  fi
  ln -sfn "$main/$item" "$dir/$item"
done
echo "$dir ready; log in once: run claude in a folder that uses it and type /login"
