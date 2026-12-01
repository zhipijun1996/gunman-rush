#!/usr/bin/env bash
# Record the native player camera continuously and trim by control-driver frame marks.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../../.." && pwd)
out=$(realpath -m "${1:?Output directory}")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$out"
cd "$repo"
export LIBGL_ALWAYS_SOFTWARE=${LIBGL_ALWAYS_SOFTWARE:-1}
export LP_NUM_THREADS=${LP_NUM_THREADS:-1}
capture(){
  local name=$1
  shift
  GUNMAN_DATA_HOME="$work/$name-profile" bash tools/godot.sh --path production --audio-driver Dummy --rendering-method gl_compatibility "$@" > "$work/$name.log" 2>&1 || { cat "$work/$name.log"; return 1; }
  cat "$work/$name.log"
  ! rg -q '^(ERROR|SCRIPT ERROR|FAIL)' "$work/$name.log"
}
driver="$repo/art/rooms/plains_intro/v29"
python3 "$driver/sources.py" P04 > "$work/P04-sources.json"
capture overview --fixed-fps 60 --script "$driver/overview.gd" -- P04 "$work/P04.png"
capture observations --fixed-fps 60 --script res://tests/p04_grass_camera.gd -- "$work"
python3 art/rooms/P04/compare.py "$work"
film(){
  local mode=$1 name=$2 end=$3
  capture "$name" --fixed-fps 30 --resolution 800x450 --write-movie "$work/$name.avi" --script res://tests/plains_ravine.gd -- "$mode"
  rg -q "V43 ROADS $mode failures=0" "$work/$name.log"
  local first last audio_start audio_end
  first=$(awk '$1=="ROAD_FRAME" && $2=="start" {print $3}' "$work/$name.log")
  last=$(awk -v mark="$end" '$1=="ROAD_FRAME" && $2==mark {print $3+6}' "$work/$name.log")
  [[ -n "$first" && -n "$last" && "$last" -gt "$first" ]]
  audio_start=$(awk -v n="$first" 'BEGIN{print n/30}')
  audio_end=$(awk -v n="$last" 'BEGIN{print n/30}')
  ffmpeg -nostdin -v error -y -i "$work/$name.avi" -vf "trim=start_frame=$first:end_frame=$last,setpts=PTS-STARTPTS" -af "atrim=start=$audio_start:end=$audio_end,asetpts=PTS-STARTPTS" -threads 1 -c:v libx264 -preset veryfast -crf 22 -maxrate 1100k -bufsize 1200k -c:a aac -b:a 80k -pix_fmt yuv420p -movflags +faststart "$work/$name.mp4"
  rm -- "$work/$name.avi"
}
film hidden P04 end
film P04 P04-main gear
python3 "$driver/sources.py" P04 | cmp - "$work/P04-sources.json"
cp "$work/"*.png "$work/"*.mp4 "$work/P04-cover-compare.jpg" "$work/P04-sources.json" "$out/"
