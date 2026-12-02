#!/usr/bin/env bash
# Capture the three rooms and the decision at each real receiving bank.
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
output=$(realpath -m "${1:?Review directory}")
cd "$root"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export GUNMAN_DATA_HOME="$scratch/profile"
for record in "${@:2}";do
  room=${record%%:*}
  mode=${record#*:}
  mkdir -p "$output/$room"
  if [[ "$mode" == overview ]];then
    bash tools/godot.sh --path production --audio-driver Dummy --fixed-fps 60 --script "$root/art/rooms/plains_intro/v29/overview.gd" -- "$room" "$output/$room/$room.png"
    continue
  fi
  result="$output/$room/$room"
  [[ "$mode" == road ]] && result="$result-road"
  bash tools/godot.sh --path production --audio-driver Dummy --fixed-fps 30 --resolution 800x450 --write-movie "$scratch/take.avi" --script res://tests/plains_backridge.gd -- "$mode" >"$scratch/take.log" 2>&1 || { cat "$scratch/take.log"; exit 1; }
  cat "$scratch/take.log"
  rg -q 'PLAINS BACKRIDGE failures=0' "$scratch/take.log"
  start=$(awk '$1=="RIDGE_FRAME" && $2=="start"{print $3}' "$scratch/take.log")
  end=$(awk '$1=="RIDGE_FRAME" && $2=="end"{print $3}' "$scratch/take.log")
  ffmpeg -v error -nostdin -y -i "$scratch/take.avi" -vf "trim=start_frame=$start:end_frame=$end,setpts=PTS-STARTPTS" -af "atrim=start=$(awk -v n="$start" 'BEGIN{print n/30}'):end=$(awk -v n="$end" 'BEGIN{print n/30}'),asetpts=PTS-STARTPTS" -c:v libx264 -crf 21 -preset veryfast -pix_fmt yuv420p -threads 2 -c:a aac -b:a 80k -movflags +faststart "$result.mp4"
  rm "$scratch/take.avi"
done
