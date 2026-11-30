#!/usr/bin/env bash
# Capture a production room at native size and its real-time touch route.
set -euo pipefail
case "${1-}" in
  P01|P02|P03|P04|P05|P06|P16|P17|P19|P20) room=$1 ;;
  *) echo 'Usage: record.sh P01|P02|P03|P04|P05|P06|P16|P17|P19|P20 OUTPUT_DIRECTORY' >&2; exit 2 ;;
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
play="$here/play.gd"
case "$room" in
  P04|P05|P06|P16|P17|P19|P20) play="$here/../../$room/play.gd" ;;
esac
if [[ "$room" == "P06" ]]; then
  for route in road cargo tower roots; do
    capture "$route" --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/$route.avi" --script "$play" -- P06 "$route"
    python3 "$here/export.py" --mill "$route" P06 "$scratch/$route.avi" "$scratch/$route.log" "$scratch"
    rm -- "$scratch/$route.avi"
  done
else
  capture play --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/world.avi" --script "$play" -- "$room"
  python3 "$here/export.py" "$room" "$scratch/world.avi" "$scratch/play.log" "$scratch"
fi
if [[ "$room" == "P04" ]]; then
  python3 "$here/export.py" --niche P04 "$scratch/world.avi" "$scratch/play.log" "$scratch"
elif [[ "$room" == "P05" ]]; then
  python3 "$here/export.py" --high-road P05 "$scratch/world.avi" "$scratch/play.log" "$scratch"
  capture descent --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/descent.avi" --script "$here/../../P05/descent.gd" -- P05
  python3 "$here/export.py" --descent P05 "$scratch/descent.avi" "$scratch/descent.log" "$scratch"
elif [[ "$room" == "P19" ]]; then
  capture briar --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/briar.avi" --script "$here/../../P19/briar.gd" -- P19
  python3 "$here/export.py" --briar P19 "$scratch/briar.avi" "$scratch/briar.log" "$scratch"
elif [[ "$room" == "P01" ]]; then
  capture low --fixed-fps 30 --resolution 1280x720 --write-movie "$scratch/low.avi" --script "$here/play.gd" -- P01 low
  python3 "$here/export.py" --low P01 "$scratch/low.avi" "$scratch/low.log" "$scratch"
fi
inputs >"$scratch/after.json"
if ! cmp -s "$scratch/$room-sources.json" "$scratch/after.json"; then
  echo 'One or more capture inputs changed while the room was being recorded.' >&2
  diff -u "$scratch/$room-sources.json" "$scratch/after.json" >&2 || true
  exit 1
fi
for file in "$scratch/$room-"*.png "$scratch/$room-"*.mp4 "$scratch/$room-"*.jpg "$scratch/$room-sources.json"; do cp "$file" "$out/"; done

if [[ "$room" == "P05" ]]; then
  for file in F01-root_route.png F01-root_attempt.png P06-north_road.png; do cp "$scratch/$file" "$out/"; done
fi
