#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
d="$PWD/build/m51/encounter"
mkdir -p "$d"
export GUNMAN_DATA_HOME="$d/data"
if (( $# == 0 )); then
 set -- live-pit-0 live-hop-0 static-pit-0 empty-pit-0 live-road-0 static-road-0 empty-road-0 \
  charge2510-road-0 charge2570-road-0 charge2610-road-0 charge2610-road-30 charge2610-road-60 \
  charge2610-road-90 charge2610-road-120 charge2610-road-150 charge2610-road-180 \
  charge2610-road-210 charge2610-road-240 static-bells-0 charge2610-bells-0 \
  static-retreat-0 charge2610-retreat-0 charge2610-shoot-0 charge2610-push-0 charge2610-quick-0 charge2610-push-120
fi
bash tools/godot.sh --headless --fixed-fps 60 --path production --script "$PWD/tools/m51/encounter.gd" -- "$d" "$@"
