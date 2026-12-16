#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export ART1_ID="${1:?choose a, b, c or d}" ART1_MODE="${2:-review}"
[[ "$ART1_ID" =~ ^[a-d]$ && "$ART1_MODE" =~ ^(review|proof)$ ]] || exit 2
project="$PWD/build/space2/project"
test -f "$project/space2/main.tscn" || { echo "Run bash experiments/space2/run.sh stage first"; exit 2; }
if [[ ! -e "$project/art1" ]]; then ln -s "$PWD/experiments/art1" "$project/art1"; fi
test "$project/art1" -ef "$PWD/experiments/art1"
export DISPLAY="${DISPLAY:-:176}" LP_NUM_THREADS=2 LIBGL_ALWAYS_SOFTWARE=1
export SPACE_OUT="$PWD/build/art1/$ART1_ID/$ART1_MODE" GUNMAN_DATA_HOME="$PWD/build/space2/user"
mkdir -p "$SPACE_OUT"
sha256sum experiments/art1/{render.gd,render.sh,"$ART1_ID"/*.gd} >"$SPACE_OUT/source.sha"
args=(--path "$project" --disable-vsync --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility --script "$PWD/experiments/art1/render.gd" --fixed-fps 60 --quit-after 3000)
capture(){
 local tag=$1; shift
 if ! bash tools/godot.sh "${args[@]}" "$@" >"$SPACE_OUT/$tag.log" 2>&1 || grep -qE 'ERROR:|SCRIPT ERROR' "$SPACE_OUT/$tag.log";then
   head -35 "$SPACE_OUT/$tag.log"
   exit 1
 fi
}
capture world --resolution 4720x2720 -- --atlas
test -s "$SPACE_OUT/atlas.png"
echo 'Atlas saved'
capture frames --resolution 1280x720 -- --case=rescue
for tick in 0080 0547 1620 1930; do test -s "$SPACE_OUT/$tick.png"; done
sha256sum --quiet -c "$SPACE_OUT/source.sha"
echo "$SPACE_OUT"
