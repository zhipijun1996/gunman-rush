#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
export M5_ROOM=$1 M5_MODE=$2 DISPLAY="${DISPLAY:-:187}" LP_NUM_THREADS="${LP_NUM_THREADS:-3}"
export M5_OUT="$PWD/build/m5/$1-$2" GUNMAN_DATA_HOME="$PWD/build/m5/data-$1-$2"
mkdir -p "$M5_OUT"
if [[ $1 == P07 ]];then export M5_ROAD=1;cp experiments/arena7/show.json "$M5_OUT/route.json"
else cp tools/m5/rescue.json "$M5_OUT/route.json";fi
args=(--path production --rendering-method gl_compatibility --resolution 1280x720 --disable-vsync --quit-after 5200)
case $2 in
sim) args+=(--headless --fixed-fps 60);;
film) args+=(--display-driver x11 --write-movie "$M5_OUT/full.avi" --fixed-fps 30);;
atlas|keys) args+=(--display-driver x11 --audio-driver Dummy --fixed-fps 60);;
esac
bash tools/godot.sh "${args[@]}" --script res://tests/m5/take.gd >"$M5_OUT/log" 2>&1 || { head -30 "$M5_OUT/log"; exit 1; }
grep -E "M5|ERROR|movie" "$M5_OUT/log" |head
! grep -Eq 'ERROR:|SCRIPT ERROR' "$M5_OUT/log"
