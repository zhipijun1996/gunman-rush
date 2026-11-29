#!/usr/bin/env bash
# Capture a production v29 room at native size and its real-time touch route.
set -euo pipefail
case "${1-}" in
  P01|P02|P03) room=$1 ;;
  *) echo 'Usage: record.sh P01|P02|P03 OUTPUT_DIRECTORY' >&2; exit 2 ;;
esac
out=$(realpath -m "${2:?Specify an output directory}")
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../../../.."
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$out"
inputs() {
  python3 "$here/sources.py" "$room"
}
inputs >"$scratch/$room-sources.json"
capture() {
  local title=$1
  shift
  ROOM_REVIEW_STILLS="$scratch" GUNMAN_DATA_HOME="$scratch/profile-$title" bash tools/godot.sh --path production --audio-driver Dummy "$@" >"$scratch/$title.log" 2>&1 || {
    cat "$scratch/$title.log" >&2
    return 1
  }
  cat "$scratch/$title.log"
  if rg -q '^(ERROR|SCRIPT ERROR|V29_FAIL|WARNING: [0-9]+ ObjectDB instances)' "$scratch/$title.log"; then return 1; fi
}
capture overview --fixed-fps 60 --script "$here/overview.gd" -- "$room" "$scratch/$room-overview.png"
capture play --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/world.avi" --script "$here/play.gd" -- "$room"
python3 "$here/export.py" "$room" "$scratch/world.avi" "$scratch/play.log" "$scratch"
inputs >"$scratch/after.json"
if ! cmp -s "$scratch/$room-sources.json" "$scratch/after.json"; then
  echo 'One or more capture inputs changed while the room was being recorded.' >&2
  diff -u "$scratch/$room-sources.json" "$scratch/after.json" >&2 || true
  exit 1
fi
for file in "$scratch/$room-"*.png "$scratch/$room-play.mp4" "$scratch/$room-cover.jpg" "$scratch/$room-sources.json"; do cp "$file" "$out/"; done
