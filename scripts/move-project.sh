#!/usr/bin/env bash
# move-project: move a project folder from this laptop to a dev box (default desk-dev), whole: also what is
# not in git (.env, data, unpushed commits), minus what can be rebuilt (same rules as archive-project).
# The laptop copy is then put aside in ~/projects/.moved/<path>: hidden from the Ctrl-A f picker, still in
# wsl-backup, there to fall back on. Delete it by hand after a few weeks (Bram, 21 Dec: keep a little while,
# not long term). Dry run unless --go.
#
#   move-project prive/training            what would move, and what would be left out
#   move-project --go prive/training       move it
#   MOVE_HOST=other-box move-project ...   another dev box (same ~/projects layout there)
set -euo pipefail

HOST="${MOVE_HOST:-desk-dev}"
PROJECTS_ROOT="$(realpath "${PROJECTS_ROOT:-$HOME/projects}")"
MOVED_ROOT="$PROJECTS_ROOT/.moved"
# Same as archive-project. Python venvs by their pyvenv.cfg, below.
EXCLUDE_NAMES=(node_modules __pycache__ .pytest_cache .mypy_cache .ruff_cache
  .tox .nox .next .nuxt .turbo .svelte-kit .parcel-cache .terraform .gradle
  .ipynb_checkpoints)

GO=0; TARGET=""
for a in "$@"; do
  case "$a" in
    --go) GO=1 ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option: $a" >&2; exit 2 ;;
    *) [[ -z "$TARGET" ]] || { echo "one project at a time" >&2; exit 2; }; TARGET=$a ;;
  esac
done
[[ -n "$TARGET" ]] || { echo "usage: move-project [--go] <folder under ~/projects>" >&2; exit 2; }
if [[ -d "$TARGET" ]]; then DIR=$(realpath "$TARGET"); else DIR=$(realpath -m "$PROJECTS_ROOT/$TARGET"); fi
[[ -d "$DIR" ]] || { echo "not a folder: $DIR" >&2; exit 1; }
case "$DIR" in "$PROJECTS_ROOT"/.moved/*) echo "already moved: $DIR" >&2; exit 1 ;;
  "$PROJECTS_ROOT"/*) ;; *) echo "refusing: $DIR is not under $PROJECTS_ROOT" >&2; exit 1 ;; esac
REL=${DIR#"$PROJECTS_ROOT"/}
q() { printf '%q' "$1"; }
r() { ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$HOST" "$@"; }

# Customer data marked .no-backup must never leave this machine (see wsl-backup): such a project does not move.
nb=$(find "$DIR" -name .no-backup -type f -printf '%h\n' 2>/dev/null | head -3)
[[ -z "$nb" ]] || { echo "refusing: customer data marked .no-backup in:"; echo "$nb"; exit 1; }

# Something still running in the folder (an agent, a shell, a dev server) would be cut off by the move.
busy=()
for p in /proc/[0-9]*; do
  c=$(readlink "$p/cwd" 2>/dev/null) || continue
  [[ $c == "$DIR" || $c == "$DIR"/* ]] && busy+=("${p#/proc/} $(tr '\0' ' ' < "$p/cmdline" | cut -c1-60)")
done

ex=()
for n in "${EXCLUDE_NAMES[@]}"; do ex+=(--exclude "$n/"); done
while read -r v; do ex+=(--exclude "/${v#"$DIR"/}/"); done \
  < <(find "$DIR" -name pyvenv.cfg -type f -not -path '*/node_modules/*' -printf '%h\n' 2>/dev/null)

echo "Project : $REL"
echo "To      : $HOST:projects/$REL"
echo "Laptop  : put aside in ${MOVED_ROOT/#$HOME/\~}/$REL"
if git -C "$DIR" rev-parse --git-dir >/dev/null 2>&1; then
  echo "Git     : remote $(git -C "$DIR" remote get-url origin 2>/dev/null || echo 'none (the dev box copy will be the only live one)')"
  echo "          $(git -C "$DIR" status --porcelain | wc -l) changed or untracked paths (they move along)"
  up=$(git -C "$DIR" rev-list --count '@{u}..' 2>/dev/null || true)
  [[ -n "$up" && "$up" != 0 ]] && echo "          $up commits not pushed (they move along)"
fi
echo "Left out (rebuild there):"
{ name_expr=(); for n in "${EXCLUDE_NAMES[@]}"; do name_expr+=(-name "$n" -o); done; unset 'name_expr[-1]'
  find "$DIR" -type d \( "${name_expr[@]}" \) -prune -print 2>/dev/null
  find "$DIR" -name pyvenv.cfg -type f -not -path '*/node_modules/*' -printf '%h\n' 2>/dev/null
} | sort -u | awk -v d="$DIR/" 'k == "" || index($0, k "/") != 1 { k = $0; sub(d, "  "); print }' | sed -n '1,10p'
stats=$(rsync -a -n --stats "${ex[@]}" "$DIR/" "/nonexistent-$$/" 2>/dev/null | grep -E 'Number of files:|Total file size:' || true)
echo "$stats" | sed 's/^/  /'
((${#busy[@]})) && { echo "Running in it now (close these first):"; printf '  %s\n' "${busy[@]}"; }

r "test -e projects/$(q "$REL")" && { echo "ABORT: $HOST:projects/$REL already exists"; exit 1; }
[[ -e "$MOVED_ROOT/$REL" ]] && { echo "ABORT: $MOVED_ROOT/$REL already exists"; exit 1; }
echo "Not moved: anything outside the folder it uses (logins in ~ such as ~/.garminconnect, timers, cron)."
((GO)) || { echo; echo "Dry run. Move it with: move-project --go $REL"; exit 0; }
((${#busy[@]})) && { echo "ABORT: close what runs in the folder first"; exit 1; }

echo; echo "Copying..."
r "mkdir -p projects/$(q "$(dirname "$REL")")"
rsync -a --info=stats1 "${ex[@]}" "$DIR/" "$HOST:projects/$REL/"
echo "Checking (checksums)..."
diff=$(rsync -a -n -c --itemize-changes "${ex[@]}" "$DIR/" "$HOST:projects/$REL/")
[[ -z "$diff" ]] || { echo "ABORT: copy differs, laptop copy left in place:"; echo "$diff" | head; exit 1; }
# Claude Code's sessions and memory for this folder live outside it, keyed by its path (the same on the box).
cc="$HOME/.claude/projects/$(printf '%s' "$DIR" | tr '/.' '--')"
if [[ -d "$cc" ]]; then
  echo "Copying Claude Code sessions and memory ($(du -sh "$cc" | cut -f1))..."
  r "mkdir -p .claude/projects"
  rsync -a --ignore-existing "$cc/" "$HOST:.claude/projects/$(basename "$cc")/"
fi
mkdir -p "$(dirname "$MOVED_ROOT/$REL")"
mv "$DIR" "$MOVED_ROOT/$REL"
echo "moved to $HOST:projects/$REL on $(date +%F)" > "$MOVED_ROOT/$REL/MOVED.txt"
echo "OK: $REL is on $HOST; laptop copy in $MOVED_ROOT/$REL (delete after a few weeks)."
echo "Open it with Ctrl-A f ($HOST:$REL). Rebuild what was left out there (uv sync, npm install, ...)."
