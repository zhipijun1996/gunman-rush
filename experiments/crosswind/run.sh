#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
here=experiments/crosswind
p="$PWD/build/space2/project"
test -f "$p/space2/main.tscn" || { echo 'Use bash experiments/space2/run.sh stage first'; exit 2; }
for module in art1 art15 art2 crosswind; do
 if [[ ! -e "$p/$module" ]];then ln -s "$PWD/experiments/$module" "$p/$module";fi
 test "$p/$module" -ef "$PWD/experiments/$module"
done
mode=${1:-play}
layer=${2:-art}
route=${3:-probe}
[[ "$mode" =~ ^(play|atlas|sim|film|keys|bench|session)$ && "$layer" =~ ^(grey|art)$ && "$route" =~ ^[a-zA-Z0-9_]+$ ]] || exit 2
export CW_MODE="$mode" CW_OUT="$PWD/build/crosswind/$layer-$route-$mode"
export GUNMAN_DATA_HOME="$PWD/build/space2/user" LP_NUM_THREADS=3 DISPLAY="${DISPLAY:-:176}"
mkdir -p "$CW_OUT"
args=(--path "$p" --rendering-method gl_compatibility)
flags=()
if [[ "$layer" == art ]];then flags+=(--art);fi
if [[ "$mode" == play ]];then exec bash tools/godot.sh "${args[@]}" --resolution 1280x720 -- "${flags[@]}"; fi
if [[ "$mode" == sim ]];then args+=(--headless); else args+=(--display-driver x11);fi
if [[ "$mode" == atlas ]];then args+=(--resolution 3680x1640);flags+=(--atlas);else args+=(--resolution 1280x720);flags+=("--case=$route");fi
if [[ "$mode" == film ]];then mkdir -p "$CW_OUT/clip";fi
find "$here" experiments/art2 experiments/art15/{v2,v4} -type f \( -name '*.gd' -o -name '*.tscn' -o -name '*.png' -o -name '*.svg' -o -name '*.json' -o -name '*.webp' \) -print0 | sort -z |xargs -0 sha256sum > "$CW_OUT/source.sha"
bash tools/godot.sh "${args[@]}" --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 6100 --script "$PWD/$here/capture.gd" -- "${flags[@]}" >"$CW_OUT/run.log" 2>&1 || { head -30 "$CW_OUT/run.log";exit 1; }
if grep -qE 'ERROR:|SCRIPT ERROR' "$CW_OUT/run.log";then head -26 "$CW_OUT/run.log";exit 1;fi
tail -1 "$CW_OUT/run.log"
