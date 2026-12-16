#!/usr/bin/env bash
# Put only the two experiment directories into a disposable copy of production.
set -euo pipefail
cd "$(dirname "$0")/../.."
base="$PWD/build/space2"
project="$base/project"
export GUNMAN_DATA_HOME="$base/user"
export SPACE_OUT="${SPACE_OUT:-$base/evidence}"
mkdir -p "$SPACE_OUT"
if [[ ${1:-} == stage ]]; then
  if [[ -e $project ]]; then
    echo "Existing project. Move $project aside before restaging." >&2
    exit 2
  fi
  cp -a production "$project"
  for sub in art0 space2; do ln -s "$PWD/experiments/$sub" "$project/$sub"; done
  sed -i 's@^run/main_scene=.*@run/main_scene="res://space2/main.tscn"@; /^enabled=PackedStringArray/d' "$project/project.godot"
  bash tools/godot.sh --headless --path "$project" --import
  exit
fi
if [[ ! -f $project/space2/main.tscn ]]; then echo "Run $0 stage first" >&2; exit 2; fi
engine=(bash tools/godot.sh --path "$project" --audio-driver Dummy)
case "${1:-play}" in
  play) "${engine[@]}" ;;
  check) "${engine[@]}" --headless --fixed-fps 60 --quit-after 15000 -- --case="${2:-forward}" ;;
  snap)
    export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
    export LP_NUM_THREADS="${LP_NUM_THREADS:-2}"
    SPACE_PHOTO=1 "${engine[@]}" --disable-vsync --display-driver x11 --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 -- --case="${2:-probe}" ;;
  atlas|film)
    export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
    export LP_NUM_THREADS="${LP_NUM_THREADS:-2}"
    opt=(--disable-vsync --display-driver x11 --rendering-method gl_compatibility --script "$PWD/experiments/space2/capture.gd")
    if [[ $1 == atlas ]]; then
      "${engine[@]}" "${opt[@]}" --resolution 4720x2720 --fixed-fps 60 -- --atlas
    else
      take="${2:-forward}"
      [[ $take =~ ^[a-zA-Z0-9_-]+$ ]] || exit 2
      export SPACE_FRAMES
      SPACE_FRAMES=$(mktemp -d "$SPACE_OUT/frames.XXXXXX")
      trap 'rm -rf "$SPACE_FRAMES"' EXIT
      "${engine[@]}" "${opt[@]}" --resolution 1280x720 --fixed-fps 30 --quit-after 7500 -- --case="$take"
      ffmpeg -nostdin -loglevel error -y -framerate 30 -i "$SPACE_FRAMES/%05d.jpg" -an -c:v libx264 -threads 2 -pix_fmt yuv420p -preset veryfast -crf 17 -movflags +faststart "$SPACE_OUT/$take.mp4"
    fi ;;
  *) echo "stage | play | check CASE | snap CASE | film CASE | atlas" >&2; exit 2 ;;
esac
