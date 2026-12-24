#!/usr/bin/env bash
# Stage the approved greybox and the new presentation only in a disposable copy.
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD/build/a07"
here="$PWD/experiments/a07"
base="$PWD/experiments/arena7"
project="$root/project"
export A07=${1:-C} A7_MODE=${2:-keys}
name=${3:-show}
[[ $A07 =~ ^[ABCDEFG]$ && $A7_MODE =~ ^(keys|film|sim|play|live)$ && $name =~ ^[a-z0-9_]+$ ]]
mkdir -p "$root"
exec 8>"$root/.stage"
flock 8
if [[ ! -d "$project" ]]; then cp -a production "$project"; fi
[[ -f "$project/project.godot" && ! "$project" -ef production ]]
if [[ ! -e "$project/.godot/global_script_class_cache.cfg" ]]; then
    bash tools/godot.sh --headless --path "$project" --import
fi
link_file() {
    if [[ ! -L "$2" ]]; then ln -s "$1" "$2"; fi
    [[ "$1" -ef "$2" ]]
}
mkdir -p "$project/arena7"
for pack in art1 art15 art2 a07; do link_file "$PWD/experiments/$pack" "$project/$pack"; done
for path in "$PWD"/tests/arena7/*.gd "$base"/carrier.gd; do
    link_file "$path" "$project/arena7/${path##*/}"
done
link_file "$base/flock.gd" "$project/arena7/base_flock.gd"
link_file "$here/edge.gd" "$project/arena7/flock.gd"
link_file "$here/framing.gd" "$project/arena7/framing.gd"
link_file "$here/ensemble.gd" "$project/arena7/slate.gd"
room="$project/rooms/world/P07.json"
[[ ! "$room" -ef production/rooms/world/P07.json ]]
python3 "$here/stage_room.py" "$base/room.json" "$root/room.next"
if ! cmp -s "$room" "$root/room.next"; then mv "$root/room.next" "$room"; else rm "$root/room.next"; fi
link_file "$room" "$project/arena7/room.json"
flock -u 8
export A7_OUT="$root/$A07-$name-$A7_MODE"
mkdir -p "$A7_OUT"
exec 9>"$A7_OUT/.lock"
flock -n 9 || exit 2
rm -f "$A7_OUT"/{ready,next,finished,[0-9]*.jpg,clip/[0-9]*.jpg,[0-9]*.png}
cp "$room" "$A7_OUT/room.json"
if [[ $A7_MODE == live ]]; then
    export A7_ROUTE=""
else
    cp "${A07_INPUT:-$base/$name.json}" "$A7_OUT/sequence.json"
    export A7_ROUTE="$A7_OUT/sequence.json"
fi
export A7_DEVICE=touch A7_STOCK=0 A7_SLATE=1
export A7_KEYS="${A7_KEYS:-68,196,304,338,384,458,612,652,686,826,860,910,966,1160,1264}"
export GUNMAN_DATA_HOME="$A7_OUT/user" LP_NUM_THREADS="${LP_NUM_THREADS:-3}" DISPLAY="${DISPLAY:-:186}"
[[ $A7_MODE != film ]] || mkdir -p "$A7_OUT/clip"
fingerprint(){
  (find experiments/a07 experiments/art2 experiments/art15/{v2,v4} -type f \( -name '*.gd' -o -name '*.png' -o -name '*.gdshader' -o -name '*.webp' \) -print0 | sort -z | xargs -0 sha256sum
  sha256sum tests/arena7/*.gd experiments/arena7/{carrier,flock}.gd experiments/a07/{stage_room.py,run.sh} "$room" "$project"/config/imported_world/current.lock.json)
}
fingerprint > "$A7_OUT/source.sha"
args=(--path "$project" --rendering-method gl_compatibility --resolution 1280x720 --audio-driver Dummy --disable-vsync)
if [[ $A7_MODE == sim ]];then args+=(--headless);else args+=(--display-driver x11);fi
if [[ $A7_MODE != play ]];then args+=(--fixed-fps 60 --quit-after 40000);fi
log="$A7_OUT/run.log"
bash tools/godot.sh "${args[@]}" --script res://arena7/capture.gd > "$log" 2>&1 || { tail -36 "$log";exit 1; }
if grep -qE 'ERROR:|SCRIPT ERROR' "$log" || [[ "$A7_MODE" != play && ! -f "$A7_OUT/finished" ]]; then head -46 "$log";exit 1;fi
tail -1 "$log"
if [[ $A7_MODE == film ]]; then fingerprint | diff - "$A7_OUT/source.sha";fi
