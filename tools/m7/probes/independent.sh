#!/usr/bin/env bash
# Run from repository root after assembling the four-room lab.
set -euo pipefail
lab=$(realpath "${M7_LAB:-build/m7/lab4}")
here=$(dirname "$0")
if (( $# == 0 )); then set -- direct loop; fi
for take in "$@"; do
    case "$take" in
        direct) export M7_ROUTE=back ;;
        loop) export M7_ROUTE=main ;;
        *) echo "Expected direct or loop"; exit 2 ;;
    esac
    export M7_OUT="$(realpath -m "build/m7/replay7/$take-$$")"
    export GUNMAN_DATA_HOME="$M7_OUT/data"
    mkdir -p "$GUNMAN_DATA_HOME"
    cp "$lab/.m7-staged" "$M7_OUT/version.txt"
    cat "$M7_OUT/version.txt"
    echo "M7_OUT=$M7_OUT"
    driver="$M7_OUT/driver.gd"
    # Reuse the untouched start, contacts log, crossings and receipt checks.
    # No segment routes or per-room authored callbacks.
    sed '/^func m7_path()/,/^func m7_check_save(/{ /^func m7_check_save(/!d; }
         /^func m7_default_station()/,$d
         s/return await m7_setup_probe()/return false/' tools/m7/walk/control.gd > "$driver"
    cat "$here/independent.gd" >> "$driver"
    sha256sum "$driver" "$lab/tests/fixtures/pr175/P08.json" "$lab"/rooms/world/{P08,P10,P11,P12,P06,P07}.json "$lab"/m7/*.gd > "$M7_OUT/inputs.sha256"
    bash tools/godot.sh --path "$lab" --resolution 1280x720 --rendering-method gl_compatibility --disable-vsync --fixed-fps 30 --quit-after 12000 --headless --script "$driver" 2>&1 | tee "$M7_OUT/log"
    grep -q '^M7 PASS ' "$M7_OUT/log"
    if grep -E 'SCRIPT ERROR|ERROR:' "$M7_OUT/log"; then exit 1; fi
    sha256sum "$M7_OUT"/{log,trace.csv,finish.json} > "$M7_OUT/results.sha256"
done
