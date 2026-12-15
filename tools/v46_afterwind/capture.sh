#!/bin/bash
# Needs a graphics display (or Xvfb) and ffmpeg. Run after a Web build.
set -eu -o pipefail
cd "$(dirname "$0")"
out=$(realpath "${1:?build.sh output directory}")
g=(bash ../../tools/godot.sh)
if [ -n "${GODOT:-}" ]; then g=("$GODOT"); fi
dist="$out/dist"
python3 ship.py "$out/web" "$dist"
node verify.cjs "$dist" "$out/web"
for branch in high low; do
  movie=sunset
  if [ "$branch" = low ];then movie=channel;fi
  clip="$out/$branch"
  mkdir -p "$clip/home"
  WIND_TEST="$branch" WIND_FILM="$clip" XDG_DATA_HOME="$clip/home" GUNMAN_DATA_HOME="$clip/home" \
  "${g[@]}" --path "$out/project" --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 4450 >"$clip/log" 2>&1
  grep "AFTERWIND $branch ok=true" "$clip/log"
  python3 film.py "$clip" "$dist/$movie.mp4"
done
python3 exhibit.py "$dist" "$out/high" "$out/low"
