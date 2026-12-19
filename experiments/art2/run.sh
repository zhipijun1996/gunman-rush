#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export TIDE_MODE=${1:-play} TIDE_OFF=${2:-}
[[ $TIDE_MODE =~ ^(actor|atlas|proof|review|film|bench|switch|play)$ && $TIDE_OFF =~ ^[a-z,]*$ ]] || exit 2
project=$PWD/build/space2/project
test -f "$project/space2/main.tscn" || { echo 'Stage with bash experiments/space2/run.sh stage first'; exit 2; }
for pack in art1 art15 art2; do
  if [[ ! -e "$project/$pack" ]]; then ln -s "$PWD/experiments/$pack" "$project/$pack"; fi
  test "$project/$pack" -ef "$PWD/experiments/$pack"
done
export DISPLAY="${DISPLAY:-:176}" LP_NUM_THREADS=3 LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
export SPACE_OUT="$PWD/build/art2/$TIDE_MODE${TIDE_OFF:+-$TIDE_OFF}" GUNMAN_DATA_HOME="$PWD/build/space2/user"
mkdir -p "$SPACE_OUT"
if [[ $TIDE_MODE == film ]]; then mkdir -p "$SPACE_OUT/clip"; fi
fingerprint() {
  find experiments/art2 experiments/art15/{v2,v4} -type f \( -name '*.gd' -o -name '*.png' -o -name '*.gdshader' -o -name '*.webp' \) -print0 | sort -z | xargs -0 sha256sum
}
fingerprint > "$SPACE_OUT/source.sha"
args=(--path "$project" --display-driver x11 --rendering-method gl_compatibility --script "$PWD/experiments/art2/render.gd")
if [[ $TIDE_MODE == play ]];then exec bash tools/godot.sh "${args[@]}" --resolution 1280x720; fi
args+=(--audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 2600)
if [[ $TIDE_MODE == atlas ]];then args+=(--resolution 4720x2720 -- --atlas);else args+=(--resolution 1280x720 -- --case=rescue);fi
if ! bash tools/godot.sh "${args[@]}" > "$SPACE_OUT/run.log" 2>&1 || grep -qE 'ERROR:|SCRIPT ERROR' "$SPACE_OUT/run.log";then
 head -34 "$SPACE_OUT/run.log"; exit 1
fi
case "$TIDE_MODE" in
  actor|review|film|switch) echo "052a6a0bc3b869202382e159c78906b96c4774c9b2afc48554f1e07d5893871e  $SPACE_OUT/rescue.csv" | sha256sum --quiet -c -;;
esac
if [[ $TIDE_MODE != actor ]];then sha256sum --quiet -c "$SPACE_OUT/source.sha";fi
wc -l "$SPACE_OUT/frames.ndjson"
