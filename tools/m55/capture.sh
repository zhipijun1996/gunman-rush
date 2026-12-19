#!/usr/bin/env bash
# From the repository root, with an existing X11 server on DISPLAY.
set -euo pipefail
cd "$(dirname "$0")/../.."
kind=${1:?nest|beetle}
batch=${2:?unused batch label}
export DRAW_TICK=${3:?first tick to render}
route=${4:-tools/m55/$kind.json}
out="$PWD/build/m55/$batch/$kind"
mkdir -p "$(dirname "$out")"
mkdir "$out"
exec > "$out/commands.log" 2>&1
trap 'echo $? > "$out/status"' EXIT
set -x
unset GUNMAN_CHEST_ART
export DISPLAY=:187 LP_NUM_THREADS=2 M5_OUT="$out" M5_ROOM=P06 GUNMAN_DATA_HOME="$out/data"
export M5_MODE="$kind"
cp "$route" "$out/route.json"
raw=$(mktemp -d /dev/shm/m55-"$kind"-XXXXXXXX)
echo "$raw/movie.avi" > "$out/avi"
capture_state(){
 git rev-parse HEAD > "$out/$1.commit"
 git ls-files --cached --others --exclude-standard -z -- production tools/m5/rescue.json |
  sort -zu | python -c 'import sys,os;sys.stdout.buffer.write(b"".join(p+bytes(1) for p in sys.stdin.buffer.read().split(bytes(1)) if os.path.isfile(p)))' | xargs -0 sha256sum > "$out/$1.sha256"
 sha256sum tools/m55/capture.{gd,sh} "$route" >> "$out/$1.sha256"
}
printf '%q ' bash tools/m55/capture.sh "$@" > "$out/replay"
capture_state before
bash tools/godot.sh --identity-json > "$out/identity.json"
bash tools/godot.sh --path production --display-driver x11 --rendering-method gl_compatibility \
 --resolution 1280x720 --disable-vsync --quit-after 3600 --write-movie "$raw/movie.avi" \
 --fixed-fps 30 --script "$PWD/tools/m55/capture.gd" > "$out/log" 2>&1
capture_state after
diff -u "$out"/{before,after}.sha256 > "$out/changes.diff" || [[ $? == 1 ]]
if grep -E 'ERROR:|SCRIPT ERROR' "$out/log"; then exit 1; fi
grep '^M5 END .* ticks, P06 ' "$out/log"
grep 'Done recording movie' "$out/log"
sha256sum "$raw/movie.avi" > "$out/avi.sha256"
