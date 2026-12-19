#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
p="$PWD/build/arena7/project"
src="$PWD/experiments/arena7"
export A7_DEVICE=touch A7_CASE="${1:-death}"
[[ "$A7_CASE" =~ ^(death|win)$ ]]
room="$p/rooms/world/P07.json"
cmp "$src/room.json" "$room"
export A7_STOCK=0 A7_SLATE=1
bash "$src/stage.sh"
[[ ! "$room" -ef production/rooms/world/P07.json ]]
id="$(sha256sum "$room" | cut -c1-12)"
export A7_OUT="$PWD/build/arena7/boundary/$id/$A7_CASE"
mkdir -p "$A7_OUT"
exec 9>"$A7_OUT/.lock"
flock -n 9
rm -f "$A7_OUT"/{slot-*.json,result.json,trace.ndjson,events.ndjson}
export GUNMAN_DATA_HOME="$A7_OUT/user"
cp "$room" "$A7_OUT/room.json"
sha256sum "$room" "$src"/*.gd "$PWD"/tests/arena7/*.gd "$src"/{boundary.sh,stage.sh,checks.py} "$p"/config/imported_world/current.lock.json > "$A7_OUT/source.sha"
echo "$A7_OUT"
log="$A7_OUT/run.log"
bash tools/godot.sh --path "$p" --headless --rendering-method gl_compatibility --resolution 1280x720 --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 40000 --script res://arena7/boundary.gd >"$log" 2>&1 || { tail -40 "$log"; exit 1; }
if grep -qE 'ERROR:|SCRIPT ERROR' "$log" || ! grep -q '^end ' "$log"; then tail -40 "$log"; exit 1; fi
cmp "$room" "$A7_OUT/room.json"
python3 "$src/checks.py" "$A7_OUT"
