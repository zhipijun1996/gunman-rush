#!/usr/bin/env bash
# M7_LAB=$PWD/build/m7/p11fix bash tools/m7/probes/P11.sh [1340|1125|around|edge]
set -euo pipefail
cd "$(dirname "$0")/../../.."
lab=$(realpath "${M7_LAB:-build/m7/lab}")
export M7_CAP_TEST=${1:-1340} M7_ROUTE=P11
case "$M7_CAP_TEST" in 1340|1125|around|edge) ;; *) exit 2 ;; esac
export M7_OUT=$(realpath -m "${M7_OUT:-build/m7/p11-cap-$M7_CAP_TEST-$$}")
export GUNMAN_DATA_HOME="$M7_OUT/data"
mkdir -p "$GUNMAN_DATA_HOME"
echo "M7_OUT=$M7_OUT"
cat tools/m7/walk/{control,boundaries}.gd tools/m7/probes/P11.gd > "$M7_OUT/driver.gd"
bash tools/godot.sh --path "$lab" --resolution 1280x720 --rendering-method gl_compatibility --disable-vsync --fixed-fps 30 --headless --quit-after 4000 --script "$M7_OUT/driver.gd" 2>&1 | tee "$M7_OUT/log"
grep -q '^M7 PASS ' "$M7_OUT/log"
! grep -E 'SCRIPT ERROR|ERROR:' "$M7_OUT/log"
