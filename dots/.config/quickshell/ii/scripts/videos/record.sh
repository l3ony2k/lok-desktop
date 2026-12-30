#!/usr/bin/env bash
# record.sh [--fullscreen | --region "X,Y WxH"] [--sound]
# Starts a screen recording, or stops the one that is running.
# The region is in logical coordinates of the whole layout, as slurp prints it.
# Encodes on the GPU when it can: 4K costs about 0.1 of a core that way, almost 4 with x264.

CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/illogical-impulse/config.json"
say() { notify-send -a Recorder "$@"; }

# The running instance reports the result itself when wf-recorder ends.
if pgrep -x wf-recorder >/dev/null; then
    pkill -INT -x wf-recorder
    exit 0
fi

region="" sound=0 fullscreen=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        --region) region="${2:-}"; [[ -n "$region" ]] || { say "Recording cancelled" "No region given"; exit 1; }; shift ;;
        --sound) sound=1 ;;
        --fullscreen) fullscreen=1 ;;
    esac
    shift
done

dir="$(jq -r '.screenRecord.savePath // ""' "$CONFIG_FILE" 2>/dev/null)"
dir="${dir:-$HOME/Videos}"
mkdir -p "$dir" || { say -u critical "Recording failed" "Cannot write to $dir"; exit 1; }
file="$dir/recording_$(date '+%Y-%m-%d_%H.%M.%S').mp4"

args=()
if [[ $fullscreen -eq 1 ]]; then
    args+=(-o "$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')")
else
    if [[ -z "$region" ]]; then region="$(slurp 2>/dev/null)" || { say -e -t 2500 "Recording cancelled"; exit 1; }; fi
    args+=(--geometry "$region")
fi
# What is heard now: the monitor of the default output, not of every output
[[ $sound -eq 1 ]] && args+=(--audio="$(pactl get-default-sink).monitor")

# wf-recorder writes limited-range BT.601 but labels it full range, which plays back washed out
args+=(-p color_range=tv -p colorspace=smpte170m)

log="$(mktemp)"; trap 'rm -f "$log"' EXIT
say -e -t 1500 "Recording" "Use the same shortcut to stop"
gpu=/dev/dri/renderD128
started=$SECONDS; status=1
if [[ -w $gpu ]]; then
    wf-recorder "${args[@]}" -c h264_vaapi -d "$gpu" -f "$file" >"$log" 2>&1 </dev/null; status=$?
fi
# No GPU encoder: it fails at once and leaves nothing useful behind
if [[ $status -ne 0 && $((SECONDS - started)) -lt 3 ]]; then
    rm -f "$file"
    wf-recorder "${args[@]}" --pixel-format yuv420p -f "$file" >"$log" 2>&1 </dev/null; status=$?
fi

if [[ ! -s "$file" ]]; then
    say -u critical "Recording failed" "$(grep -iE 'error|fail|invalid' "$log" | tail -1)"
    exit 1
fi
case "$(say -A open=Play -A folder="Show in folder" "Recording saved" "$(basename "$file"), $(du -h "$file" | cut -f1)")" in
    open) xdg-open "$file" ;;
    folder) xdg-open "$dir" ;;
esac
