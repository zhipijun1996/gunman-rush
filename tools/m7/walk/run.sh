#!/usr/bin/env bash
# From repo root. M7_LAB points at an assembled lab. Each take gets a private save and script.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export M7_ROUTE=${1:-main}
if (($#)); then shift; fi
lab=$(realpath "${M7_LAB:-build/m7/lab}")
export M7_OUT=$(realpath -m "${M7_OUT:-build/m7/walk/$M7_ROUTE-$$}")
mkdir -p "$M7_OUT"
export GUNMAN_DATA_HOME="$M7_OUT/data"
mkdir -p "$GUNMAN_DATA_HOME"
driver="$M7_OUT/driver.gd"
python3 -B tools/m7/walk/compose.py "$lab"
echo "M7_OUT=$M7_OUT"
args=()
if [[ -z ${M7_FILM:-} ]]; then args+=(--headless); fi
bash tools/godot.sh --path "$lab" --resolution "${M7_SIZE:-1280x720}" --rendering-method gl_compatibility --disable-vsync --fixed-fps 30 \
    --quit-after 12000 "${args[@]}" "$@" --script "$driver" 2>&1 | tee "$M7_OUT/log"
grep -q '^M7 PASS ' "$M7_OUT/log"
! grep -E 'SCRIPT ERROR|ERROR:' "$M7_OUT/log"
