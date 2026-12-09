#!/usr/bin/env bash
# claude-profile: make (or repair) a second Claude Code config dir, ~/.claude-<name>, for another
# claude.ai account. It gets its own login (.credentials.json, .claude.json); everything that is
# "how Bram works" links back to ~/.claude, so both accounts share it:
#   CLAUDE.md, skills, agents, commands, hooks, settings, keybindings, voice, plugins, plans,
#   projects (per-project memory and session transcripts, so --resume and memory carry over),
#   history.jsonl (prompt history).
# Runtime state (sessions, jobs, caches, telemetry) stays per account.
#
#   claude-profile rawc      then: cd into a rawc project, run claude, /login with that account
#
# Which folders use which profile: _profiles_for_dir in ~/.bashrc (sets CLAUDE_CONFIG_DIR).
set -euo pipefail

name="${1:?usage: claude-profile <name>}"
main="$HOME/.claude"
dir="$HOME/.claude-$name"
shared=(CLAUDE.md skills agents commands hooks settings.json keybindings.json voice plugins plans
  projects history.jsonl)

mkdir -p "$dir"
chmod 700 "$dir"
for item in "${shared[@]}"; do
  [ -e "$main/$item" ] || continue
  if [ -e "$dir/$item" ] && [ ! -L "$dir/$item" ]; then
    echo "skip $dir/$item: exists and is not a link (move it away to share $main/$item)" >&2
    continue
  fi
  ln -sfn "$main/$item" "$dir/$item"
done
echo "$dir ready; log in once: run claude in a folder that uses it and type /login"
