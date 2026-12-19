#!/usr/bin/env bash
# Stage this standalone room without modifying the active world or its save.
set -euo pipefail
cd "$(dirname "$0")/../.."
base="$PWD/build/art0"
project="$base/project"
if [[ ${1:-} == stage ]]; then
  mkdir -p "$base"
  if [[ -e $project ]]; then
    echo "Stage already exists. Move build/art0/project aside before restaging." >&2
    exit 2
  fi
  cp -a production "$project"
  ln -s "$PWD/experiments/art0" "$project/art0"
  sed -i 's@^run/main_scene=.*@run/main_scene="res://art0/main.tscn"@; /^enabled=PackedStringArray/d' "$project/project.godot"
  bash tools/godot.sh --headless --path "$project" --import
  exit
fi
export GUNMAN_DATA_HOME="$base/user"
export ART0_OUT="${ART0_OUT:-$base/evidence}"
mkdir -p "$ART0_OUT"
if [[ ! -f $project/art0/main.tscn ]]; then echo "Run $0 stage first" >&2; exit 2; fi
fps=60
if [[ ${1:-play} == film ]]; then fps=30; fi
engine=(bash tools/godot.sh --path "$project" --fixed-fps "$fps" --audio-driver Dummy)
case "${1:-play}" in
 play) bash tools/godot.sh --path "$project" --audio-driver Dummy ;;
 check) "${engine[@]}" --headless --quit-after 5400 -- --case="${2:-forward}" ;;
 atlas|film)
    export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
    export LP_NUM_THREADS="${LP_NUM_THREADS:-3}"
    opt=(--disable-vsync --display-driver x11 --rendering-method gl_compatibility --script "$PWD/experiments/art0/capture.gd")
    if [[ $1 == atlas ]]; then
      "${engine[@]}" "${opt[@]}" --resolution 4720x2720 -- --atlas
    else
      case_name="${2:-forward}"
      export ART0_FRAMES
      ART0_FRAMES=$(mktemp -d "$ART0_OUT/frames.XXXXXX")
      trap 'rm -rf "$ART0_FRAMES"' EXIT
      "${engine[@]}" "${opt[@]}" --resolution 1280x720 --quit-after 5400 -- --case="$case_name"
      ffmpeg -nostdin -loglevel error -y -framerate 30 -i "$ART0_FRAMES/%05d.jpg" -an -c:v libx264 -threads 3 -vf format=yuv420p -crf 17 -movflags +faststart "$ART0_OUT/$case_name.mp4"
    fi ;;
 *) echo "stage | play | check CASE | film CASE | atlas" >&2; exit 2 ;;
esac
