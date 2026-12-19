#!/usr/bin/env bash
# A7_DEVICE=touch|pad|keyboard A7_KEYS=0,10 bash experiments/arena7/run.sh keys probe
set -euo pipefail
cd "$(dirname "$0")/../.."
here="$PWD/experiments/arena7"
build="$PWD/build/arena7"
project="$build/project"
mode="${1:-play}"
name="${2:-probe}"
[[ "$name" =~ ^[A-Za-z0-9_-]+$ ]] || exit 2
if [[ $mode == step ]]; then
    exec python3 - "$build/$name-live" "${3:-}" <<'PY'
from pathlib import Path
import sys, json, time
folder, msg = Path(sys.argv[1]), sys.argv[2]
ready = folder / 'ready'
def wait():
    for _ in range(2400):
        if ready.exists():
            return
        time.sleep(.05)
    sys.exit('No live session')
wait()
if msg:
    request = json.loads(msg)
    assert isinstance(request,list)
    pending = folder / 'request'
    pending.write_text(json.dumps(request))
    ready.unlink()
    pending.replace(folder / 'next')
    if not request:
        sys.exit()
    wait()
print(folder / ready.read_text().strip())
PY
fi
[[ "$mode" =~ ^(sim|film|atlas|keys|play|live)$ ]] || exit 2
[[ -f "$project/project.godot" && ! "$project" -ef production ]] || { echo "Stage a separate production copy at $project first."; exit 2; }
bash "$here/stage.sh"
export A7_DEVICE="${A7_DEVICE:-touch}" DISPLAY="${DISPLAY:-:177}" LP_NUM_THREADS="${LP_NUM_THREADS:-3}"
[[ "$A7_DEVICE" =~ ^(touch|pad|keyboard)$ ]] || exit 2
export A7_MODE="$mode" A7_NAME="$name" A7_OUT="$build/$name-$mode"
export GUNMAN_DATA_HOME="$A7_OUT/user"
mkdir -p "$A7_OUT"
exec 9>"$A7_OUT/.lock"
flock -n 9 || { echo "Already running $name-$mode"; exit 2; }
rm -f "$A7_OUT"/{ready,next,finished,atlas.png,*.jpg,[0-9]*.png,clip/[0-9]*.jpg,steps.ndjson}
if [[ "$mode" == film ]]; then mkdir -p "$A7_OUT/clip"; fi
doc=production/rooms/world/P07.json
if [[ -f "$here/room.json" && "${A7_STOCK:-0}" != 1 ]]; then doc="$here/room.json"; fi
room="$project/rooms/world/P07.json"
[[ ! "$room" -ef production/rooms/world/P07.json ]]
# Replace atomically. Multiple runs of the same document leave it untouched.
if ! cmp -s "$doc" "$room"; then
    cp "$doc" "$room.$$"
    mv "$room.$$" "$room"
fi
cp "$room" "$A7_OUT/room.json"
if [[ -n "${A7_ROUTE:-}" ]]; then
    if [[ "$A7_ROUTE" != res://* ]]; then A7_ROUTE="$(realpath -e "$A7_ROUTE")"; fi
    export A7_ROUTE
elif [[ "$name" == route && -f "$here/route.gd" ]]; then
    export A7_ROUTE=res://arena7/route.gd
elif [[ -f "$here/$name.json" ]]; then
    export A7_ROUTE="$here/$name.json"
elif [[ "$name" != probe && "$mode" != live && "$mode" != play ]]; then
    echo "Missing $here/$name.json"; exit 2
fi
if [[ -n "${A7_ROUTE:-}" && "$A7_ROUTE" != res://* ]]; then
    if [[ ! "$A7_ROUTE" -ef "$A7_OUT/sequence.json" ]]; then cp "$A7_ROUTE" "$A7_OUT/sequence.json"; fi
    export A7_ROUTE="$A7_OUT/sequence.json"
fi
sha256sum "$here"/*.gd "$PWD"/tests/arena7/*.gd "$here"/{run,stage}.sh "$room" "$project"/config/imported_world/current.lock.json > "$A7_OUT/source.sha"
args=(--path "$project" --rendering-method gl_compatibility --resolution 1280x720 --audio-driver Dummy --disable-vsync)
if [[ "$mode" == sim ]]; then args+=(--headless); else args+=(--display-driver x11); fi
if [[ "$mode" != play ]]; then args+=(--fixed-fps 60 --quit-after 40000); fi
log="$A7_OUT/run.log"
bash tools/godot.sh "${args[@]}" --script res://arena7/capture.gd >"$log" 2>&1 || { tail -40 "$log"; exit 1; }
if grep -qE 'ERROR:|SCRIPT ERROR' "$log" || [[ "$mode" != play && ! -f "$A7_OUT/finished" ]]; then tail -40 "$log"; exit 1; fi
cmp "$A7_OUT/room.json" "$room"
tail -1 "$log"
