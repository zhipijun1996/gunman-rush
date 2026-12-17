#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export M7_ROUTE=${1:-P11}
if (($#)); then shift; fi
[[ "$M7_ROUTE" =~ ^[a-zA-Z0-9_]+$ ]] || exit 2
case "${M7_ROUTE,,}" in
    p11_back) default_door=d012 ;;
    *) default_door=d013 ;;
esac
export M7_ENTRY=${M7_ENTRY:-$default_door}
[[ $M7_ENTRY == d012 || $M7_ENTRY == d013 ]] || exit 2
lab=$(realpath "${M7_LAB:-build/m7-r1/lab}")
[[ -f "$lab/.m7r1-staged" ]] || { echo 'Assemble the M7-R1 lab first.' >&2; exit 2; }
export M7_SIZE=${M7_SIZE:-1280x720}
export M7_OUT=$(realpath -m "${M7_OUT:-build/m7-r1/walk/$M7_ROUTE-$$}")
mkdir -p "$M7_OUT"
export GUNMAN_DATA_HOME="$M7_OUT/data"
mkdir -p "$GUNMAN_DATA_HOME"
driver="$M7_OUT/driver.gd"
piece=${M7_DRIVER:-tools/m7r1/P11.gd}
if [[ -z ${M7_DRIVER:-} && ! -f $piece ]]; then piece=tools/m7r1/rooms/P11.gd; fi
if [[ -n ${M7_REPLAY:-} ]]; then
    export M7_REPLAY=$(realpath -e "$M7_REPLAY")
    [[ $M7_REPLAY != "$M7_OUT/tape.csv" ]] || exit 2
    piece=/dev/null
fi
{ cat tools/m7r1/control.gd; echo; cat "$piece"; echo; } > "$driver.tmp"
mv "$driver.tmp" "$driver"
cp "$lab/.m7r1-staged" "$M7_OUT/lab.sha256"
echo "M7_OUT=$M7_OUT"
args=()
if [[ -z ${M7_FILM:-} ]]; then
    args+=(--headless)
else
    if [[ "$M7_FILM" != res://* ]]; then export M7_FILM=$(realpath -e "$M7_FILM"); fi
    export M7_RAW=$(realpath -m "${M7_RAW:-$M7_OUT/raw.mp4}")
fi
bash tools/godot.sh --path "$lab" --resolution "$M7_SIZE" --rendering-method gl_compatibility --disable-vsync --fixed-fps 30 \
    --quit-after 12000 "${args[@]}" "$@" --script "$driver" 2>&1 | tee "$M7_OUT/log"
grep -q '^M7 PASS ' "$M7_OUT/log"
if grep -E 'SCRIPT ERROR|ERROR:' "$M7_OUT/log"; then exit 1; fi
