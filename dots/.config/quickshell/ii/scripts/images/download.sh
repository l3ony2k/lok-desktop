#!/usr/bin/env bash
# download.sh URL FILE [USER-AGENT]: fetch URL into FILE unless it is already there.
# The file only appears once it is complete; an HTTP error leaves nothing behind.
[ -s "$2" ] && exit 0
mkdir -p "$(dirname "$2")"
part="$2.part.$$"
trap 'rm -f "$part"' EXIT
curl -fsSL --max-time 30 ${3:+-A "$3"} -o "$part" --url "$1" && [ -s "$part" ] && mv -f "$part" "$2"
