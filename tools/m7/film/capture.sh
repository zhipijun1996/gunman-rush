#!/usr/bin/env bash
# Run from a clean, assembled build. Use a new batch for every attempt.
set -euo pipefail
cd "$(dirname "$0")/../../.."
batch=${1:?new batch name}
kind=${2:?atlas or main or a single route for rehearsal}
[[ "$batch" =~ ^[[:alnum:]_-]+$ && "$kind" =~ ^(atlas|main|P[0-9]{2})$ ]]
export M7_LAB=$(realpath "${M7_LAB:-build/m7/lab}")
export M7_SIZE=${M7_SIZE:-960x540} M7_BASE=${M7_BASE:-0} LP_NUM_THREADS=2
export M7_OUT="/dev/shm/m7film/$batch/$kind"
[[ -f "$M7_LAB/.m7-staged" ]]
mkdir -p "$(dirname "$M7_OUT")"
mkdir "$M7_OUT"
printf '%s\n' "$M7_OUT"
out="$M7_OUT"
export GUNMAN_DATA_HOME="$out/data"
unset GUNMAN_CHEST_ART
xvfb=${XVFB:-$(command -v Xvfb || echo /tmp/x46/usr/bin/Xvfb)}
printf 'M7_LAB=%q M7_BASE=%q M7_SIZE=%q XVFB=%q bash tools/m7/film/capture.sh %q %q\n' \
    "$M7_LAB" "$M7_BASE" "$M7_SIZE" "$xvfb" "$batch" "$kind" > "$out/replay"
exec > "$out/commands.log" 2>&1
trap 'rc=$?; echo "$rc" > "$out/status"; if [[ -n ${xpid:-} ]]; then kill "$xpid" || :; wait "$xpid" || :; fi' EXIT
set -x
source_state(){
    git rev-parse HEAD > "$out/$1.commit"
    (cd "$M7_LAB"; find -L . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "$out/$1.sha256"
    sha256sum tools/m7/film/{atlas.gd,capture.sh,stream.gd,review.py} >> "$out/$1.sha256"
    if [[ $kind != atlas ]]; then
        sha256sum tools/m7/walk/{control.gd,run.sh} >> "$out/$1.sha256"
        for room in P08 P12 P11 P10; do
            src="tools/m7/rooms/$room.gd"
            if [[ ! -f $src || $M7_BASE == 1 ]]; then src="tools/m7/walk/$room.gd"; fi
            sha256sum "$src" >> "$out/$1.sha256"
        done
    fi
}
source_state before
cp "$M7_LAB/.m7-staged" "$out/version"
bash tools/godot.sh --identity-json > "$out/identity.json"
ffmpeg -version > "$out/ffmpeg.txt"
"$xvfb" -displayfd 3 -screen 0 3840x2160x24 -nolisten tcp 3>"$out/display" >"$out/xvfb.log" 2>&1 &
xpid=$!
for i in {1..100}; do
    if [[ -s "$out/display" ]]; then break; fi
    sleep .05
done
[[ -s "$out/display" ]]
export DISPLAY=":$(cat "$out/display")"
rc=0
if [[ $kind == atlas ]]; then
    bash tools/godot.sh --path "$M7_LAB" --resolution 1280x720 --fixed-fps 30 --display-driver x11 \
        --rendering-method gl_compatibility --audio-driver Dummy --disable-vsync \
        --script "$PWD/tools/m7/film/atlas.gd" --quit-after 900 > "$out/log" 2>&1 || rc=$?
else
    export M7_FILM="$PWD/tools/m7/film/stream.gd" M7_RAW="$out/original.mp4"
    bash tools/m7/walk/run.sh "$kind" --display-driver x11 --audio-driver Dummy || rc=$?
fi
echo "$rc" > "$out/runner.status"
source_state after
diff -u "$out"/{before,after}.sha256 > "$out/changes.diff"
(( rc == 0 ))
if grep -E 'ERROR:|SCRIPT ERROR|^M7 FAIL' "$out/log"; then exit 1; fi
if [[ $kind == atlas ]]; then
    grep -q '^ATLAS COMPLETE' "$out/log"
    (cd "$out"; sha256sum P{08,12,11,10,06,07}.png > atlas.sha256)
else
    grep -q '^FFMPEG EXIT 0' "$out/log"
    grep -q "^M7 PASS $kind " "$out/log"
    (cd "$out"; sha256sum original.mp4 log trace.csv driver.gd finish.json > source.sha256)
    python3 tools/m7/film/review.py "$out"
fi
echo COMPLETE
