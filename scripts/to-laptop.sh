#!/usr/bin/env bash
# to-laptop: send files from this box to the Windows laptop's Downloads folder, over Tailscale (Taildrop).
# Gives this box no access to the laptop: it can only drop files there. The laptop must be on.
#
#   to-laptop list.pdf recipe.pdf     files
#   to-laptop week-52                 every file in a folder (not its subfolders)
#   LAPTOP=name to-laptop ...         another Tailscale device (default: the one Windows device)
set -euo pipefail
case "${1:-}" in ""|-h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
files=()
for a in "$@"; do
  if [[ -d "$a" ]]; then while IFS= read -r -d '' f; do files+=("$f"); done < <(find "$a" -maxdepth 1 -type f ! -name '.*' -print0 | sort -z)
  elif [[ -f "$a" ]]; then files+=("$a")
  else echo "no such file: $a" >&2; exit 1; fi
done
((${#files[@]})) || { echo "nothing to send" >&2; exit 1; }
to="${LAPTOP:-}"
if [[ -z "$to" ]]; then
  mapfile -t win < <(tailscale status --json | jq -r '.Peer[] | select(.OS == "windows") | "\(.DNSName | split(".")[0]) \(.Online)"')
  ((${#win[@]} == 1)) || { echo "${#win[@]} Windows devices on Tailscale; set LAPTOP=<name>" >&2; exit 1; }
  to=${win[0]% *}
  [[ ${win[0]##* } == true ]] || { echo "$to is off or asleep: nothing sent, try again when it is on" >&2; exit 1; }
fi
sudo -n timeout 300 tailscale file cp "${files[@]}" "$to:" || { echo "sending to $to failed" >&2; exit 1; }
printf 'sent to Downloads on %s: %s\n' "$to" "$(printf '%s, ' "${files[@]##*/}" | sed 's/, $//')"
