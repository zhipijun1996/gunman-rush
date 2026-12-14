#!/usr/bin/env bash
# Usage: bash run.sh east|west|east-seam|west-seam|early-cutter|paired DEST [--capture]
# DEST is a fresh directory. Capture requires a display and ffmpeg.
set -euo pipefail
script_dir=$(cd "$(dirname "$0")" && pwd)
repo=$(git -C "$script_dir" rev-parse --show-toplevel)
mode=${1:?route mode required}
case "$mode" in east|west|east-seam|west-seam|early-cutter|paired) ;; *) exit 2 ;; esac
out=$(realpath -m "${2:?fresh output directory required}")
mkdir "$out"
export P11_ROUTE="$mode" GUNMAN_DATA_HOME="$out/profile"
case "$mode" in east|west|east-seam|west-seam) export P11_TRACE_FILE="$out/trace.json" ;; esac
args=(--headless)
options=()
if [[ ${3:-} == --capture ]]; then
  args=(--audio-driver Dummy --resolution 960x540)
  options=("--frames=$out/frames" --clip=route)
fi
{
  sha256sum "$script_dir"/../P{10,11}-candidate.json | sed 's@ .*/@  @'
  bash "$repo/tools/godot.sh" "${args[@]}" --path "$repo/production" --fixed-fps 60 --script "$script_dir/play.gd" -- P11 "${options[@]}"
} > "$out/run.log" 2>&1
if grep -Eq 'SCRIPT ERROR|^ERROR:|^FAIL ' "$out/run.log"; then
  exit 1
fi
if [[ "$mode" != paired && "$mode" != early-cutter ]]; then
  python3 - "$out/trace.json" <<'CHECK'
import json
import sys
from pathlib import Path
if json.loads(Path(sys.argv[1]).read_text()).get("status") != "complete":
    raise SystemExit("native route did not reach the receiving room")
CHECK
fi
if [[ ${3:-} == --capture ]]; then
  quality=(-crf 26)
  ffmpeg -v error -framerate 30 -i "$out/frames/%04d.jpg" -c:v libx264 -threads 2 "${quality[@]}" -pix_fmt yuv420p -movflags +faststart "$out/route.mp4"
fi
