#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export PALETTE="${1:?choose v1 v2 v4}" MODE="${2:-review}"
[[ "$PALETTE" =~ ^v[124]$ && "$MODE" =~ ^(proof|review|film)$ ]] || exit 2
project=$PWD/build/space2/project
test -f "$project/space2/main.tscn" || { echo "Run bash experiments/space2/run.sh stage first"; exit 2; }
for pack in art1 art15; do
  if [[ ! -e "$project/$pack" ]]; then ln -s "$PWD/experiments/$pack" "$project/$pack"; fi
  test "$project/$pack" -ef "$PWD/experiments/$pack"
done
export DISPLAY="${DISPLAY:-:176}" LP_NUM_THREADS=2 LIBGL_ALWAYS_SOFTWARE=1
export SPACE_OUT="$PWD/build/art15/$PALETTE/$MODE" GUNMAN_DATA_HOME="$PWD/build/space2/user"
mkdir -p "$SPACE_OUT"
src=experiments/art15/$PALETTE
if [[ $PALETTE == v1 ]]; then src=experiments/art1/a; fi
find "$src" experiments/art15/render.gd experiments/art15/run.sh -type f \( -name '*.gd' -o -name '*.png' -o -name '*.sh' -o -name '*.webp' -o -name '*.gdshader' \) -print0 | sort -z | xargs -0 sha256sum > "$SPACE_OUT/source.sha"
args=(--path "$project" --disable-vsync --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility --script "$PWD/experiments/art15/render.gd" --fixed-fps 60 --quit-after 3000)
capture(){
 local tag=$1; shift
 if ! PASS_KIND=$tag bash tools/godot.sh "${args[@]}" "$@" >"$SPACE_OUT/$tag.log" 2>&1 || grep -qE 'ERROR:|SCRIPT ERROR' "$SPACE_OUT/$tag.log";then
   head -32 "$SPACE_OUT/$tag.log"; exit 1
 fi
 echo "$PALETTE $tag done"
}
if [[ $MODE == film ]]; then
  cmp "$SPACE_OUT/source.sha" "$SPACE_OUT/../review/source.sha"
  cp "$SPACE_OUT/../review/ground.png" "$SPACE_OUT/"
  mkdir -p "$SPACE_OUT/clip"
else
  capture atlas --resolution 4720x2720 -- --atlas
  capture bake --resolution 4720x2720 -- --atlas
fi
capture "$MODE" --resolution 1280x720 -- --case=rescue
# 0547 is an odd tick. It belongs to the gallery, outside the 30 fps stream.
if [[ $MODE != film ]]; then test -s "$SPACE_OUT/0547.png"; fi
for tick in 0080 1620 1930; do test -s "$SPACE_OUT/$tick.png"; done
sha256sum --quiet -c "$SPACE_OUT/source.sha"
if [[ $MODE != proof ]];then
  echo "052a6a0bc3b869202382e159c78906b96c4774c9b2afc48554f1e07d5893871e  $SPACE_OUT/rescue.csv" | sha256sum --quiet -c -
fi
if [[ $MODE == film ]];then
  test "$(find "$SPACE_OUT/clip" -name '*.jpg' | wc -l)" = 1088
  python3 experiments/art15/encode.py "$PALETTE"
fi
