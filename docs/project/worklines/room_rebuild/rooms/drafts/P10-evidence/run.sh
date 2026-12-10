#!/usr/bin/env bash
# Usage: bash run.sh MODE NEW_DIRECTORY [--capture]
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
repo=$(git -C "$here" rev-parse --show-toplevel)
out=$(realpath -m "${2:?provide a fresh output directory}")
case "${1:?provide a route mode}" in
  intake-before|intake-after) input=(); trace=0 ;;
  approach)          input=(evade rail watch-gate fire-gate reaction); trace=1 ;;
  collector)         input=(reverse hud-check); trace=1 ;;
  bypass)            input=(reverse bypass); trace=1 ;;
  intercept)         input=(evade rail short counter); trace=1 ;;
  wait-on-seed)      input=(evade rail short late watch-gate); trace=1 ;;
  with-wall)         input=(with-wall evade rail watch-gate fire-gate); trace=1 ;;
  survey)            input=(evade rail observe); trace=1 ;;
  previous-survey)   input=(evade rail observe previous); trace=0 ;;
  retry)             input=(evade observe try-again); trace=1 ;;
  catch)             input=(evade fall); trace=0 ;;
  previous-catch)    input=(evade fall old-floor previous); trace=0 ;;
  gate-wait)         input=(evade rail watch-gate hud-check); trace=1 ;;
  reaction)          input=(evade rail watch-gate fire-gate reaction); trace=1 ;;
  return-hud)        input=(reverse hud-check); trace=1 ;;
  previous-gate-hud) input=(evade rail watch-gate hud-check previous-camera); trace=0 ;;
  previous-return-hud) input=(reverse hud-check previous-camera); trace=0 ;;
  missed-jump)       input=(miss); trace=0 ;;
  hold-with-charger) input=(hold); trace=0 ;;
  hold-without-charger) input=(hold quiet); trace=0 ;;
  mistimed-wheel)    input=(reverse mistimed-wheel); trace=0 ;;
  crown-pass)        input=(upper rush equipped-arrival); trace=1 ;;
  crown)             input=(upper live); trace=0 ;;
  *) echo 'Unknown route mode' >&2; exit 2 ;;
esac
mkdir -- "$out"
export GUNMAN_DATA_HOME="$out/profile" P10_CANDIDATES_DIR="$(dirname -- "$here")"
driver="$here/play.gd"
unset P10_TRACE P10_INTAKE_BEFORE
case "$1" in
  intake-before)
    export P10_INTAKE_BEFORE=1 P10_CANDIDATES_DIR="$out/baseline"
    mkdir "$P10_CANDIDATES_DIR"
    git -C "$repo" show '0c076e6:docs/project/worklines/room_rebuild/rooms/drafts/P10-candidate.json' > "$P10_CANDIDATES_DIR/P10-candidate.json"
    driver="$here/intake.gd"
    ;;
  intake-after) driver="$here/intake.gd" ;;
esac
if ((trace)); then export P10_TRACE="$out/trace.json"; fi
display=(--headless)
capture=()
if [[ ${3:-} == --capture ]]; then
  display=(--audio-driver Dummy)
  capture=("--frames=$out/frames" --clip=whole)
fi
{
  source_doc="$P10_CANDIDATES_DIR/P10-candidate.json"
  case "$1" in
    previous-survey|previous-catch) source_doc="$here/baseline-42b6.json" ;;
    previous-gate-hud|previous-return-hud) source_doc="$here/baseline-89db.json" ;;
  esac
  sha256sum "$source_doc" "$(dirname -- "$here")"/P{11,22}-candidate.json | sed 's@ .*/@  @'
  bash "$repo/tools/godot.sh" "${display[@]}" --resolution 960x540 --path "$repo/production" --fixed-fps 60 --script "$driver" -- "${input[@]}" "${capture[@]}"
} > "$out/run.log" 2>&1
if grep -Eq 'SCRIPT ERROR|^ERROR:|^FAIL ' "$out/run.log"; then
  exit 1
fi
if ((trace)); then
  python3 - "$out/trace.json" <<'CHECK'
import json
import sys
from pathlib import Path
record = json.loads(Path(sys.argv[1]).read_text())
if record.get("status") != "complete":
    raise SystemExit("route trace did not complete")
CHECK
fi
if [[ ${3:-} == --capture ]]; then
  ffmpeg -v error -framerate 30 -i "$out/frames/%04d.jpg" -c:v libx264 -threads 2 -crf 26 -pix_fmt yuv420p -movflags +faststart "$out/route.mp4"
fi
