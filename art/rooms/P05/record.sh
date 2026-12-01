#!/usr/bin/env bash
# Render both choices at normal speed from separate fresh saves.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../../.." && pwd)
dest=${1:?Output directory}
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p05-review.XXXXXX")
trap 'rm -rf "$work"' EXIT
export LIBGL_ALWAYS_SOFTWARE=${LIBGL_ALWAYS_SOFTWARE:-1}
export LP_NUM_THREADS=${LP_NUM_THREADS:-2}
export LP_NATIVE_VECTOR_WIDTH=${LP_NATIVE_VECTOR_WIDTH:-256}
export MESA_SHADER_CACHE_DISABLE=true
export P05_REVIEW_STILLS="$dest"
engine=(bash "$repo/tools/godot.sh" --path "$repo/production" --audio-driver Dummy --resolution 960x540 --rendering-method gl_compatibility --fixed-fps 30)
recorder="$repo/art/rooms/P05/play.gd"
sources="$repo/art/rooms/plains_intro/v29/sources.py"

trim_take() {
    local take=$1 marker=$2 start length
    local log="$work/$take.log"
    grep -Eq 'PLAINS P05 failures=0 checks=[1-9]' "$log"
    read -r start length < <(awk -v m="$marker" '$1==m {a=$2} $1=="REVIEW_END" && $2>a && a>0 {printf "%.6f %.6f\n", a/30, ($2-a)/30}' "$log")
    ffmpeg -v error -y -ss "$start" -i "$work/$take.avi" -t "$length" -vf scale=960:540 \
        -c:v libx264 -threads 2 -preset veryfast -crf 25 -maxrate 740k -bufsize 900k -pix_fmt yuv420p \
        -c:a aac -b:a 80k -movflags +faststart "$work/P05-$take.mp4"
}

python3 "$sources" P05 > "$work/before.json"
export GUNMAN_DATA_HOME="$work/overview-profile"
"${engine[@]}" --script "$repo/art/rooms/plains_intro/v29/overview.gd" -- P05 "$dest/P05.png"
for take in town forest; do
    args=()
    marker=REVIEW_BEGIN
    if [[ $take == forest ]]; then args=(-- west); marker=FOREST_BEGIN; fi
    export GUNMAN_DATA_HOME="$work/$take-profile"
    "${engine[@]}" --write-movie "$work/$take.avi" --script "$recorder" "${args[@]}" >"$work/$take.log" 2>&1 || { cat "$work/$take.log"; exit 1; }
    trim_take "$take" "$marker"
done
printf "file '%s'\n" P05-town.mp4 P05-forest.mp4 > "$work/takes.txt"
ffmpeg -v error -y -f concat -safe 1 -i "$work/takes.txt" -c copy -movflags +faststart "$dest/P05.mp4"
cp "$work/P05-town.mp4" "$work/P05-forest.mp4" "$dest/"
python3 "$sources" P05 > "$work/after.json"
cmp "$work/before.json" "$work/after.json"
cp "$work/before.json" "$dest/P05-sources.json"
