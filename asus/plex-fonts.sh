#!/usr/bin/env bash
# asus/plex-fonts.sh — install the IBM Plex Sans family (official TTFs from github.com/IBM/plex, SIL OFL)
# into ~/.local/share/fonts/ibm-plex. Only the TTFs are fetched (a few hundred MB), not the 1.2 GB of
# release zips. Rerun to update. Then: system-font "IBM Plex Sans"
set -euo pipefail
D=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/ibm-plex
W=${XDG_CACHE_HOME:-$HOME/.cache}/plex-src; mkdir -p "$W" "$D"
[ -d "$W/plex/.git" ] || git clone -q --depth 1 --filter=blob:none --no-checkout https://github.com/IBM/plex.git "$W/plex"
cd "$W/plex"
p=()
for f in plex-sans plex-sans-condensed plex-sans-arabic plex-sans-devanagari plex-sans-hebrew plex-sans-thai plex-sans-thai-looped; do p+=("packages/$f/fonts/complete/ttf"); done
for f in plex-sans-sc plex-sans-tc plex-sans-jp plex-sans-kr; do p+=("packages/$f/fonts/complete/ttf/unhinted"); done
git checkout -q HEAD -- LICENSE.txt "${p[@]}"   # one batch fetch of the missing blobs
find "${p[@]}" -name '*.ttf' -exec cp -u -t "$D" {} +
cp -u LICENSE.txt "$D/"
fc-cache -f "$D"
echo "$(find "$D" -name '*.ttf' | wc -l) fonts, $(du -sh "$D" | cut -f1) in $D"
