#!/usr/bin/env bash
# From the repository root, with an existing X11 server on DISPLAY.
set -euo pipefail
cd "$(dirname "$0")/../.."
kind=${2:-beetle}
batch=${1:?new batch name}
export DRAW_TICK=0
route=tools/m56/beetle.json
out="$PWD/build/m56/capture/$batch/$kind"
mkdir -p "$(dirname "$out")"
mkdir "$out"
exec > "$out/commands.log" 2>&1
trap 'echo $? > "$out/status"' EXIT
set -x
unset GUNMAN_CHEST_ART
export DISPLAY=:187 LP_NUM_THREADS=2 M5_OUT="$out" M5_ROOM=P06 GUNMAN_DATA_HOME="$out/data"
export M5_MODE="$kind"
cp "$route" "$out/route.json"
case "$kind" in
 beetle)
  raw=$(mktemp -d /dev/shm/m56-"$kind"-XXXXXXXX)
  echo "$raw/movie.avi" > "$out/avi"
  ln -s "$raw/movie.avi" "$out/movie.avi"
  args=(--display-driver x11 --write-movie "$raw/movie.avi" --fixed-fps 30 --script "$PWD/tools/m56/capture.gd")
  ;;
 atlas) args=(--display-driver x11 --audio-driver Dummy --fixed-fps 60 --script res://tests/m5/take.gd);;
 probe)
  export DRAW_TICK=10000
  args=(--headless --fixed-fps 30 --script "$PWD/tools/m56/capture.gd")
  ;;
 *) exit 2;;
esac
capture_state(){
 git rev-parse HEAD > "$out/$1.commit"
 git ls-files --cached --others --exclude-standard -z -- production tools/m5/rescue.json |
  sort -zu | python -c 'import sys,os;sys.stdout.buffer.write(b"".join(p+bytes(1) for p in sys.stdin.buffer.read().split(bytes(1)) if os.path.isfile(p)))' | xargs -0 sha256sum > "$out/$1.sha256"
 sha256sum tools/m56/capture.{gd,sh} "$route" >> "$out/$1.sha256"
}
printf '%q ' bash tools/m56/capture.sh "$@" > "$out/replay"
capture_state before
bash tools/godot.sh --identity-json > "$out/identity.json"
bash tools/godot.sh --path production --rendering-method gl_compatibility \
 --resolution 1280x720 --disable-vsync --quit-after 3600 "${args[@]}" > "$out/log" 2>&1
capture_state after
diff -u "$out"/{before,after}.sha256 > "$out/changes.diff"
if grep -E 'ERROR:|SCRIPT ERROR' "$out/log"; then exit 1; fi
grep '^M5 END .* ticks, P06 ' "$out/log"
case "$kind" in
 atlas) sha256sum "$out/atlas.png" > "$out/atlas.sha256"; exit 0;;
 probe) exit 0;;
esac
grep 'Done recording movie' "$out/log"
sha256sum "$raw/movie.avi" > "$out/avi.sha256"
