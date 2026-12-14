#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(git -C "$here" rev-parse --show-toplevel)
mode=${1:?choose a route}
case "$mode" in high|dry|reverse|flood|west) ;; *) exit 2 ;; esac
out=$(realpath -m "${2:?supply an unused output directory}")
mkdir "$out"
export TRACE_FILE="$out/trace.json" GUNMAN_DATA_HOME="$out/profile"
if [[ "$mode" == flood || "$mode" == west ]]; then unset TRACE_FILE; fi
args=(--headless)
if [[ ${3:-} == --capture ]]; then
 export CAPTURE_DIR="$out/frames" SNAP_DIR="$out"
 args=(--audio-driver Dummy --resolution 960x540)
fi
sha256sum "$here/../P19-candidate.json" > "$out/run.log"
bash "$repo/tools/godot.sh" "${args[@]}" --path "$repo/production" --fixed-fps 60 --script "$here/play.gd" -- "$mode" >> "$out/run.log" 2>&1
if [[ ${3:-} == --capture ]]; then
 ffmpeg -loglevel error -framerate 30 -i "$out/frames/%04d.jpg" -c:v libx264 -threads 2 -crf 26 -pix_fmt yuv420p -movflags +faststart "$out/route.mp4"
fi
