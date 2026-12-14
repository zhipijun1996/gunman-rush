#!/usr/bin/env bash
# Usage: bash run.sh MODE NEW_DIRECTORY [--capture]
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
repo=$(git -C "$here" rev-parse --show-toplevel)
case "${1:-}" in
  east|crown|quarry|freight|return|miss|wall|reentry) ;;
  *) echo "Choose one of east|crown|quarry|freight|return|miss|wall|reentry" >&2; exit 2 ;;
esac
out=$(realpath -m "${2:?choose a fresh output directory}")
mkdir -- "$out"
export QUARRY_TRACE="$out/trace.json" GUNMAN_DATA_HOME="$out/profile"
display=(--headless)
capture=()
if [[ ${3:-} == --capture ]]; then
  display=(--audio-driver Dummy)
  capture=("--frames=$out/frames" --clip=whole)
  if [[ $1 == wall ]]; then export QUARRY_WALL_STILL="$out/wall.jpg"; fi
fi
{
  sha256sum "$here"/../P{13,15}-candidate.json | sed 's@ .*/@  @'
  bash "$repo/tools/godot.sh" "${display[@]}" --resolution 960x540 --path "$repo/production" --fixed-fps 60 --script "$here/play.gd" -- "${1:?choose route}" "${capture[@]}"
} > "$out/run.log" 2>&1
python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["status"]=="complete"' "$QUARRY_TRACE"
if [[ ${3:-} == --capture ]]; then
  ffmpeg -v error -framerate 30 -i "$out/frames/%04d.jpg" -c:v libx264 -threads 2 -crf 25 -pix_fmt yuv420p -movflags +faststart "$out/route.mp4"
fi
