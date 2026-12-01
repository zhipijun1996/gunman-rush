#!/usr/bin/env bash
set -euo pipefail
room=${1:?P05 or P06}
destination=${2:?output directory}
case "$room" in P05|P06) ;; *) exit 2 ;; esac
repository=$(cd "$(dirname "$0")/../../../.." && pwd)
game=${GUNMAN_GAME_DIR:-"$repository/production"}
engine=${GUNMAN_GODOT_RUNNER:-"$repository/tools/godot.sh"}
scratch=$(mktemp -d "${TMPDIR:-/tmp}/windward-${room}.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$destination"
export GUNMAN_DATA_HOME="$scratch/user"
export LIBGL_ALWAYS_SOFTWARE=${LIBGL_ALWAYS_SOFTWARE:-1}
export LP_NUM_THREADS=${LP_NUM_THREADS:-2}
export LP_NATIVE_VECTOR_WIDTH=${LP_NATIVE_VECTOR_WIDTH:-256}
export MESA_SHADER_CACHE_DISABLE=true
python3 "$repository/art/rooms/plains_intro/v29/sources.py" "$room" >"$scratch/before.json"
run=(bash "$engine" --path "$game" --audio-driver Dummy --rendering-method gl_compatibility)
"${run[@]}" --resolution 640x360 --fixed-fps 30 --script "$repository/art/rooms/plains_intro/v29/overview.gd" -- "$room" "$destination/$room.png"
"${run[@]}" --resolution 960x540 --fixed-fps 30 --write-movie "$scratch/room.avi" --script "$repository/art/rooms/$room/play.gd" >"$scratch/take.log" 2>&1 || { cat "$scratch/take.log"; exit 1; }
cat "$scratch/take.log"
first=$(awk '$1=="REVIEW_BEGIN" {print $2}' "$scratch/take.log")
last=$(awk '$1=="REVIEW_END" {print $2}' "$scratch/take.log")
[[ "$first" =~ ^[0-9]+$ && "$last" =~ ^[0-9]+$ && "$last" -gt "$first" ]]
# The camera, touch overlay and clocks all belong to the playing host. Only cut
# the opening setup and teardown, with the same trim on the audio stream.
start=$(awk -v n="$first" 'BEGIN {printf "%.6f", n/30}')
duration=$(awk -v n="$((last-first))" 'BEGIN {printf "%.6f", n/30}')
ffmpeg -hide_banner -loglevel error -y -ss "$start" -i "$scratch/room.avi" -t "$duration" -vf scale=960:-2 -c:v libx264 -crf 24 -preset veryfast -threads 2 -pix_fmt yuv420p -c:a aac -b:a 80k -movflags +faststart "$destination/$room.mp4"
python3 "$repository/art/rooms/plains_intro/v29/sources.py" "$room" >"$scratch/after.json"
cmp "$scratch/before.json" "$scratch/after.json"
cp "$scratch/before.json" "$destination/$room-sources.json"
