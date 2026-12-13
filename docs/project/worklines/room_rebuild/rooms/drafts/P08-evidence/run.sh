#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(git -C "$here" rev-parse --show-toplevel)
out=${1:?pass an unused absolute output directory}
[[ "$out" == /* && ! -e "$out" ]] || { echo "Choose a fresh absolute path"; exit 1; }
mkdir -p "$out"
export TRACE_FILE="$out/return.json"
args=(--headless)
capture=()
if [[ ${2:-} == --capture ]]; then
 args=(--audio-driver Dummy --resolution 960x540)
 capture=(--frames="$out")
fi
bash "$repo/tools/godot.sh" --path "$repo/production" --fixed-fps 60 "${args[@]}" --script "$here/play.gd" -- "${capture[@]}" >"$out/run.log" 2>&1 || { tail -20 "$out/run.log"; exit 1; }
if [[ ${2:-} == --capture ]]; then
 for clip in street well wheel lift yard; do
  ffmpeg -loglevel error -framerate 30 -i "$out/$clip/%04d.jpg" -c:v libx264 -threads 2 -crf 25 -maxrate 1450k -bufsize 1200k -pix_fmt yuv420p -movflags +faststart "$out/$clip.mp4"
 done
fi
tail -2 "$out/run.log"
