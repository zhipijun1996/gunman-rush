#!/usr/bin/env bash
set -euo pipefail
room=${1:?P03 or P04}
out=$(realpath -m "${2:?Output directory}")
repo=$(cd "$(dirname "$0")/../../.." && pwd)
cd "$repo"
case "$room" in
  P03) modes=(P03 east); labels=(P03 P03-wall) ;;
  P04) modes=(P04 hidden); labels=(P04 P04-niche) ;;
  *) exit 2 ;;
esac
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
driver="$repo/art/rooms/plains_intro/v29"
python3 "$driver/sources.py" "$room" > "$tmp/sources.json"
capture(){
  local name=$1
  shift
  GUNMAN_DATA_HOME="$tmp/profile-$name" bash tools/godot.sh --path production --audio-driver Dummy "$@" > "$tmp/$name.log" 2>&1 || { cat "$tmp/$name.log"; return 1; }
  cat "$tmp/$name.log"
  ! rg -q '^(ERROR|SCRIPT ERROR|FAIL OLD ROADS)' "$tmp/$name.log"
}
capture survey --fixed-fps 60 --script "$driver/overview.gd" -- "$room" "$tmp/$room.png"
for i in "${!modes[@]}"; do
  mode=${modes[i]}
  capture "$mode" --fixed-fps 30 --resolution 800x450 --write-movie "$tmp/route.avi" --script res://tests/plains_ravine.gd -- "$mode"
  rg -q "V43 ROADS $mode failures=0" "$tmp/$mode.log"
  first=$(awk '$1=="ROAD_FRAME" && $2=="start"{print $3}' "$tmp/$mode.log")
  if [[ "$mode" == P04 ]];then
    last=$(awk '$1=="ROAD_FRAME" && $2=="gear"{print $3+10}' "$tmp/$mode.log")
  else
    last=$(awk '$1=="ROAD_FRAME" && $2=="end"{print $3}' "$tmp/$mode.log")
  fi
  [[ -n "$first" && -n "$last" && "$last" -gt "$first" ]]
  audio_start=$(awk -v f="$first" 'BEGIN{print f/30}')
  audio_end=$(awk -v f="$last" 'BEGIN{print f/30}')
  ffmpeg -nostdin -v error -y -i "$tmp/route.avi" -vf "trim=start_frame=$first:end_frame=$last,setpts=PTS-STARTPTS" -af "atrim=start=$audio_start:end=$audio_end,asetpts=PTS-STARTPTS" -c:v libx264 -crf 23 -maxrate 850k -bufsize 1000k -preset veryfast -pix_fmt yuv420p -c:a aac -b:a 80k -movflags +faststart "$tmp/${labels[i]}.mp4"
  rm -- "$tmp/route.avi"
done
python3 "$driver/sources.py" "$room" | cmp - "$tmp/sources.json"
cp "$tmp/$room.png" "$tmp/"*.mp4 "$out/"
cp "$tmp/sources.json" "$out/$room-sources.json"
