#!/usr/bin/env bash
# Keep the independent "direct" driver and path assertions intact. Only adapt output and display.
set -euo pipefail
cd "$(dirname "$0")/../../.."
batch=${1:-extra4}
[[ "$batch" =~ ^[[:alnum:]_-]+$ ]]
export M7_LAB=$(realpath "${M7_LAB:-build/m7/lab4}")
export M7_SIZE=960x540 LP_NUM_THREADS=2
export M7_OUT="/dev/shm/m7film/$batch/direct"
export M7_FILM="$PWD/tools/m7/film/stream.gd" M7_RAW="$M7_OUT/original.mp4"
unset GUNMAN_CHEST_ART
out="$M7_OUT"
[[ -f "$M7_LAB/.m7-staged" ]]
mkdir -p "$(dirname "$out")"
mkdir "$out"
echo "$out"
xvfb=${XVFB:-$(command -v Xvfb || echo /tmp/x46/usr/bin/Xvfb)}
printf 'M7_LAB=%q XVFB=%q bash tools/m7/probes/film_direct.sh %q\n' "$M7_LAB" "$xvfb" "$batch" > "$out/replay"
exec >"$out/commands.log" 2>&1
trap 'rc=$?; echo "$rc" > "$out/status"; if [[ -n ${xpid:-} ]]; then kill "$xpid" || :; wait "$xpid" || :; fi' EXIT
set -x
source_state(){
    git rev-parse HEAD > "$out/$1.commit"
    (cd "$M7_LAB"; find -L . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > "$out/$1.sha256"
    sha256sum tools/m7/film/{stream.gd,review.py} tools/m7/probes/{independent.gd,independent.sh,film_direct.sh} \
        tools/m7/walk/control.gd >> "$out/$1.sha256"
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
runner=tools/m7/probes/independent.sh
sed -e '/^    export M7_OUT=/d' -e 's/--resolution 1280x720/--resolution 960x540/' \
    -e 's/--headless/--display-driver x11 --audio-driver Dummy/' "$runner" > "$out/record.sh"
rc=0
bash -c "$(cat "$out/record.sh")" "$runner" direct || rc=$?
echo "$rc" > "$out/runner.status"
source_state after
diff -u "$out"/{before,after}.sha256 > "$out/changes.diff"
(( rc == 0 ))
grep -q '^FFMPEG EXIT 0' "$out/log"
grep -q '^M7 PASS back ' "$out/log"
cmp "$out/version" "$out/version.txt"
(cd "$out"; sha256sum original.mp4 log trace.csv driver.gd finish.json record.sh > source.sha256)
python3 tools/m7/film/review.py "$out"
echo COMPLETE
