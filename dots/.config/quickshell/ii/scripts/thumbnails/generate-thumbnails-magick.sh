#!/usr/bin/env bash
# Thumbnails with ImageMagick, named per the Freedesktop spec (ThumbnailImage.qml looks them up).
#   generate-thumbnails-magick.sh --size normal|large|x-large|xx-large (--file PATH | --directory PATH)
# Prints "FILE <path>" and "PROGRESS n/total" as each one is ready.
set -u
size=normal mode='' target=''
while [ $# -gt 1 ]; do
    case "$1" in
        --size|-s) size=$2 ;;
        --file|-f) mode=file target=$2 ;;
        --directory|-d) mode=dir target=$2 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
    shift 2
done
case "$size" in large) px=256 ;; x-large) px=512 ;; xx-large) px=1024 ;; *) size=normal px=128 ;; esac
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/thumbnails/$size"
export px CACHE_DIR

# Same result as encodeURIComponent on each path part: byte by byte, so any language works
urlencode() {
    local LC_ALL=C str=$1 out='' c hex i
    for ((i = 0; i < ${#str}; i++)); do
        c=${str:i:1}
        case "$c" in
            [a-zA-Z0-9.~_/\!\'\(\)*-]) out+=$c ;;
            *) printf -v hex '%%%02X' "$(($(printf '%d' "'$c") & 255))"; out+=$hex ;;
        esac
    done
    printf '%s' "$out"
}
thumbnail() {
    local src=$1 hash out tmp
    hash=$(printf 'file://%s' "$(urlencode "$src")" | md5sum)
    out="$CACHE_DIR/${hash%% *}.png"
    if [ ! -f "$out" ] || [ "$src" -nt "$out" ]; then
        tmp=$(mktemp "$CACHE_DIR/.tmp.XXXXXX") || return
        # jpeg:size lets the decoder skip most of a large photo
        magick -define "jpeg:size=$((px * 2))x$((px * 2))" "$src[0]" -auto-orient -thumbnail "${px}x${px}" "png:$tmp" 2>/dev/null \
            && mv -f "$tmp" "$out" || rm -f "$tmp"
    fi
    echo "FILE $src"
}
export -f urlencode thumbnail
mkdir -p "$CACHE_DIR"

if [ "$mode" = file ] && [ -f "$target" ]; then
    thumbnail "$target"
elif [ "$mode" = dir ] && [ -d "$target" ]; then
    shopt -s nullglob nocaseglob
    target=${target%/}
    files=("$target"/*.{jpg,jpeg,png,webp,avif,bmp,svg})
    total=${#files[@]} n=0
    [ "$total" -gt 0 ] || exit 0
    jobs=$(($(nproc) / 2)); [ "$jobs" -gt 0 ] || jobs=1
    printf '%s\0' "${files[@]}" | MAGICK_THREAD_LIMIT=1 xargs -0 -n1 -P"$jobs" bash -c 'thumbnail "$1"' _ |
        while IFS= read -r line; do echo "$line"; n=$((n + 1)); echo "PROGRESS $n/$total"; done
else
    echo "not found: $target" >&2; exit 2
fi
