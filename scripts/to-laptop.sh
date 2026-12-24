#!/usr/bin/env bash
# to-laptop: put files or folders in the Windows laptop's Downloads folder, to open or review them there.
# From another box they go over Tailscale (Taildrop): that box gets no access to the laptop, it can only
# drop files, and the laptop must be on. On the laptop itself (WSL) it is a plain copy.
# A folder arrives as one zip, with its subfolders, without .git, node_modules, venvs, caches and .env files.
# A name that is already in Downloads gets a number; nothing is overwritten.
#
#   to-laptop list.pdf recipe.pdf     files
#   to-laptop week-52/*.pdf           loose files out of a folder
#   to-laptop week-52                 the folder, as week-52.zip
#   LAPTOP=name to-laptop ...         another Tailscale device (default: the one Windows device)
set -euo pipefail
case "${1:-}" in ""|-h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
for a in "$@"; do [[ -f "$a" || -d "$a" ]] || { echo "no such file or folder: $a" >&2; exit 1; }; done

to="${LAPTOP:-}" downloads=""
if [[ -z "$to" && -e /mnt/c/Windows ]]; then
  up=$(cd /mnt/c && /mnt/c/Windows/System32/cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null </dev/null | tr -d '\r')
  downloads="$(wslpath "$up")/Downloads"
  [[ -d "$downloads" ]] || { echo "no Downloads folder: $downloads" >&2; exit 1; }
elif [[ -z "$to" ]]; then
  mapfile -t win < <(tailscale status --json | jq -r '.Peer[] | select(.OS == "windows") | "\(.DNSName | split(".")[0]) \(.Online)"')
  ((${#win[@]} == 1)) || { echo "${#win[@]} Windows devices on Tailscale; set LAPTOP=<name>" >&2; exit 1; }
  to=${win[0]% *}
  [[ ${win[0]##* } == true ]] || { echo "$to is off or asleep: nothing sent, try again when it is on" >&2; exit 1; }
fi

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
files=()
for a in "$@"; do
  if [[ -f "$a" ]]; then files+=("$a"); continue; fi
  dir=$(realpath "$a"); zip="$tmp/$(basename "$dir").zip"
  [[ -e "$zip" ]] && { echo "two folders named $(basename "$dir"): send them one at a time" >&2; exit 1; }
  python3 -I - "$dir" "$zip" <<'PY'
import os, sys, zipfile
src, out = sys.argv[1:]
skip = {".git", "node_modules", "__pycache__", ".next", ".turbo", ".pytest_cache", ".mypy_cache", ".ruff_cache"}
n = 0
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, strict_timestamps=False) as z:
    for d, dirs, names in os.walk(src):
        dirs[:] = sorted(x for x in dirs if x not in skip and not os.path.exists(os.path.join(d, x, "pyvenv.cfg")))
        for f in sorted(names):
            p = os.path.join(d, f)
            if f.startswith(".env") or not os.path.isfile(p):
                continue
            z.write(p, os.path.join(os.path.basename(src), os.path.relpath(p, src)))
            n += 1
if not n:
    sys.exit(f"nothing to send in {src}")
PY
  files+=("$zip")
done

if [[ -n "$downloads" ]]; then
  to="this laptop"
  for f in "${files[@]}"; do
    b=${f##*/} stem=${f##*/} ext=""
    [[ "$b" == ?*.* ]] && { stem=${b%.*}; ext=".${b##*.}"; }
    t="$downloads/$b"; i=1
    while [[ -e "$t" ]]; do t="$downloads/$stem ($i)$ext"; i=$((i + 1)); done
    cp "$f" "$t"
  done
else
  sudo -n timeout 600 tailscale file cp "${files[@]}" "$to:" || { echo "sending to $to failed" >&2; exit 1; }
fi
printf 'in Downloads on %s: %s\n' "$to" "$(printf '%s, ' "${files[@]##*/}" | sed 's/, $//')"
