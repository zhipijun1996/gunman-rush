#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../../.." && pwd)"
id="${1:?P12, P11 or P10}"
out="${2:?Output folder}"
case "$id" in P12) segment=terrace;; P11) segment=shelter;; P10) segment=rings;; *) exit 2;; esac
mkdir -p "$out"
out="$(realpath "$out")"
frames="$(mktemp -d "${TMPDIR:-/tmp}/plains-roof-XXXXXX")"
trap 'rm -rf "$frames"' EXIT
cd "$repo"
runner=(bash tools/godot.sh --path production --audio-driver Dummy --fixed-fps 60)
"${runner[@]}" -s res://tests/v43_first_overview.gd -- "$id" "$out/$id.png"
"${runner[@]}" --resolution 800x450 -s "res://tests/plains_${id,,}.gd" -- "--clip=$segment" "--frames=$frames"
ffmpeg -hide_banner -loglevel error -framerate 30 -i "$frames/%04d.jpg" -pix_fmt yuv420p -c:v libx264 -crf 25 -preset veryfast -movflags +faststart -y "$out/$id.mp4"
