#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
batch=${1:?new batch name}
kind=${2:?atlas or P11 or P11_back}
[[ $batch =~ ^[[:alnum:]_-]+$ && $kind =~ ^(atlas|P11|P11_back)$ ]]
base=/dev/shm/r1film
out="$base/$batch/$kind"
mkdir -p "$base/$batch"
exec 9<"$base"
flock -x 9
# Serial captures. Reserve room for both copies and review sheets.
used=$(du -sb "$base" | cut -f1)
reserve=72000000
if [[ $kind == atlas ]]; then reserve=20000000; fi
((used + reserve <= 180000000)) || { echo 'Archive completed runs before proceeding.' >&2; exit 1; }
mkdir "$out"
echo "$out"
exec >"$out/commands.log" 2>&1
trap 'rc=$?; if [[ -n ${xpid:-} ]]; then kill "$xpid" || :; wait "$xpid" || :; fi; echo "$rc" > "$out/status"' EXIT
set -x
film=tools/m7r1/film
export M7_LAB=$(realpath "${M7_LAB:-build/m7-r1/lab}")
export M7_OUT="$out" M7_SIZE=960x540 LP_NUM_THREADS=2 GUNMAN_DATA_HOME="$out/data"
unset GUNMAN_CHEST_ART M7_REPLAY
mkdir "$GUNMAN_DATA_HOME"
export M7_ENTRY=d013
if [[ $kind == P11_back ]]; then export M7_ENTRY=d012; fi
xvfb=${XVFB:-/tmp/x46/usr/bin/Xvfb}
cp "$M7_LAB/.m7r1-staged" "$out/version"
printf 'M7_LAB=%q XVFB=%q ' "$M7_LAB" "$xvfb" >"$out/replay"
if [[ $kind != atlas ]]; then
    if [[ -z ${M7_DRIVER:-} ]]; then
        M7_DRIVER=tools/m7r1/P11.gd
        if [[ ! -f $M7_DRIVER ]]; then M7_DRIVER=tools/m7r1/rooms/P11.gd; fi
    fi
    export M7_DRIVER=$(realpath -e "$M7_DRIVER")
    printf 'M7_DRIVER=%q ' "$M7_DRIVER" >>"$out/replay"
fi
printf 'bash tools/m7r1/film/capture.sh %q %q\n' "$batch" "$kind" >>"$out/replay"
source_state(){
    git rev-parse HEAD >"$out/$1.commit"
    local files=(rooms/world/world_game_host.gd rooms/world/P11.json)
    (
        cd "$M7_LAB"
        cat "${files[@]}" m7/*.gd | sha256sum | cut -d' ' -f1 | diff - "$out/version"
        sha256sum .m7r1-staged "${files[@]}" m7/*.gd project.godot tests/fixtures/pr175/P08.json tests/plains_{route,touch}_driver.gd
    ) >"$out/$1.sha256"
    sha256sum tools/m7r1/{assemble.py,control.gd,run.sh} "$film"/{atlas.gd,capture.sh,stream.gd,review.py} \
        tools/m7/film/{stream.gd,review.py} >>"$out/$1.sha256"
    if [[ $kind != atlas ]]; then sha256sum "$M7_DRIVER" >>"$out/$1.sha256"; fi
}
export LC_ALL=C
source_state before
bash tools/godot.sh --identity-json >"$out/identity.json"
ffmpeg -version >"$out/ffmpeg.txt"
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
        --script "$PWD/$film/atlas.gd" --quit-after 900 >"$out/log" 2>&1 || rc=$?
else
    export M7_FILM="$PWD/$film/stream.gd" M7_RAW="$out/original.mp4" R1_STREAM="$PWD/tools/m7/film/stream.gd"
    (ulimit -f 32768; bash tools/m7r1/run.sh "$kind" --display-driver x11 --audio-driver Dummy) || rc=$?
fi
echo "$rc" >"$out/runner.status"
source_state after
diff -u "$out"/{before,after}.sha256 >"$out/changes.diff"
((rc == 0))
if grep -E 'ERROR:|SCRIPT ERROR|^M7 FAIL' "$out/log"; then exit 1; fi
if [[ $kind == atlas ]]; then
    grep -q '^ATLAS COMPLETE' "$out/log"
    files=(P11.png)
else
    grep -q '^FFMPEG EXIT 0' "$out/log"
    grep -q "^M7 PASS ${kind,,}$" "$out/log"
    cmp "$out/version" "$out/lab.sha256"
    files=(original.mp4 trace.csv tape.csv draw.csv driver.gd finish.json)
fi
(cd "$out"; sha256sum "${files[@]}" version before.sha256 after.sha256 before.commit after.commit log identity.json replay runner.status ffmpeg.txt > source.sha256)
python3 -B "$film/review.py" "$out"
(cd "$out"; sha256sum -c source.sha256; sha256sum -c delivery.sha256)
echo COMPLETE
