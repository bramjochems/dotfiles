#!/usr/bin/env bash
# win-browser: open a web address in the Windows default browser from WSL (BROWSER in ~/.bashrc), so
# xdg-open, `az login`, `gh auth login` and the like work without a Linux browser.
# rundll32 takes the address as a plain argument: cmd's `start` would cut it at the first "&".
set -euo pipefail
case "${1:-}" in
  http://* | https://*) ;;
  *) echo "usage: win-browser <http(s) address>" >&2; exit 2 ;;
esac
cd /mnt/c # Windows programs complain about a Linux working directory
exec /mnt/c/Windows/System32/rundll32.exe url.dll,FileProtocolHandler "$1"
