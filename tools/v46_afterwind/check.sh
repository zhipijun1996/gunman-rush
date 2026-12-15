#!/bin/bash
# Keep the experiment and its saves outside the installed title.
set -eu -o pipefail
cd "$(dirname "$0")"
out=$(realpath "${1:?build.sh output directory}")
g=(bash ../../tools/godot.sh)
if [ -n "${GODOT:-}" ]; then g=("$GODOT"); fi
export XDG_DATA_HOME="$out/touch-home" GUNMAN_DATA_HOME="$out/touch-home"
mkdir -p "$XDG_DATA_HOME"
unset WIND_FILM WIND_TEST
for test in smoke resume;do
  args=()
  if [ "$test" = resume ];then args=(-- --resume);fi
  "${g[@]}" --headless --verbose --path "$out/project" --fixed-fps 60 --script "$PWD/$test.gd" "${args[@]}" >"$out/$test.log" 2>&1
  grep -E '^(WIND TOUCH failures=0|AFTERWIND RESUME ok=true)' "$out/$test.log"
  if grep -E '^(SCRIPT ERROR|ERROR):' "$out/$test.log";then exit 1;fi
done
