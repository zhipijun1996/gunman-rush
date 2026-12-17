#!/usr/bin/env bash
# Invoke at repo root: bash tools/m51/capture.sh nest take-1
set -euo pipefail
cd "$(dirname "$0")/../.."
kind=${1:?nest|full|chest-old|chest-new|atlas}
batch=${2:?fresh batch name}
out="$PWD/build/m51/$batch/$kind"
mkdir -p "$(dirname "$out")"
mkdir "$out"
exec > "$out/commands.log" 2>&1
trap 'echo $? > "$out/status"' EXIT
set -x
unset GUNMAN_CHEST_ART
export DISPLAY=:187 LP_NUM_THREADS=2 M5_OUT="$out" M5_ROOM=P06 GUNMAN_DATA_HOME="$out/data"
export M5_MODE="$kind"
script="$PWD/tools/m51/capture.gd"
args=(--write-movie "$out/full.avi" --fixed-fps 30)
case "$kind" in
 nest|full) cp tools/m5/rescue.json "$out/route.json";;
 chest-old) export M5_MODE=chests;;
 chest-new) export M5_MODE=chests GUNMAN_CHEST_ART=dawn;;
 atlas) script=res://tests/m5/take.gd; args=(--audio-driver Dummy --fixed-fps 60);;
 *) exit 2;;
esac
capture_state(){
 git rev-parse HEAD > "$out/$1.commit"
 git ls-files --cached --others --exclude-standard -z -- production tools/m5/rescue.json |
  sort -zu | xargs -0 sha256sum > "$out/$1.sha256"
 sha256sum tools/m51/capture.{gd,sh} >> "$out/$1.sha256"
}
capture_state before
bash tools/godot.sh --identity-json > "$out/identity.json"
bash tools/godot.sh --path production --display-driver x11 --rendering-method gl_compatibility \
 --resolution 1280x720 --disable-vsync --quit-after 5200 "${args[@]}" --script "$script" > "$out/log" 2>&1
capture_state after
diff -u "$out"/{before,after}.sha256 > "$out/changes.diff" || [[ $? == 1 ]]
if grep -E 'ERROR:|SCRIPT ERROR' "$out/log"; then exit 1; fi
case "$kind" in
 atlas) test -s "$out/atlas.png";;
 chest-*) grep '^CHESTS END ' "$out/log";;
 *) grep '^M5 END 2238 ticks, P05 ' "$out/log";;
esac
