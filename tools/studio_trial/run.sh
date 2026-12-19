#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
out="$PWD/build/studio/runtime"
mode=${1:-run}
version=${2:-revised}
case "$version" in
  baseline) out="$out/baseline" ;;
  revised) ;;
  *) echo "Expected baseline or revised" >&2; exit 2 ;;
esac
case "$mode" in
  run|film) log="$out/log" ;;
  suite) log="$out/tests.log" ;;
  *) echo "Usage: bash tools/studio_trial/run.sh [run|suite|film] [baseline|revised]" >&2; exit 2 ;;
esac
export GUNMAN_DATA_HOME="$out/user"
mkdir -p "$GUNMAN_DATA_HOME"
args=(--headless)
if [[ $mode == film ]]; then
  command -v ffmpeg >/dev/null || { echo 'film requires ffmpeg' >&2; exit 1; }
  mkdir -p "$out/frames"
  rm -f "$out"/frames/*.jpg
  if [[ -z ${DISPLAY:-} ]]; then
    command -v Xvfb > /dev/null || { echo 'film requires DISPLAY or Xvfb in PATH' >&2; exit 1; }
    export LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=4
    : >"$out/display"
    Xvfb -displayfd 3 -screen 0 1280x720x24 -nolisten tcp 3>"$out/display" >"$out/xorg.log" 2>&1 &
    xv=$!
    trap 'kill "$xv" || :' EXIT
    for ((i=0; i<50; i++)); do
      [[ -s "$out/display" ]] && break
      sleep .1
    done
    [[ -s "$out/display" ]] || { cat "$out/xorg.log" >&2; exit 1; }
    export DISPLAY=":$(cat "$out/display")"
  fi
  args=(--audio-driver Dummy --disable-vsync --resolution 1280x720)
fi
bash tools/godot.sh "${args[@]}" --fixed-fps 60 --path production \
  --script "$PWD/tools/studio_trial/trial.gd" -- "$out" "$mode" "$version" >"$log" 2>&1 || {
  head -28 "$log"; tail -6 "$log"; exit 1
}
if grep -Eq '^(SCRIPT )?ERROR:' "$log"; then
  grep -m 5 'ERROR:' "$log" >&2
  exit 1
fi
grep '^P06 ' "$log"
if [[ $mode == film ]]; then
  ffmpeg -nostdin -loglevel error -y -framerate 30 -start_number 1 -i "$out/frames/%05d.jpg" \
    -c:v libx264 -pix_fmt yuv420p -threads 4 -preset veryfast -crf 17 -maxrate 2400k -bufsize 3600k \
    -movflags +faststart "$out/attempt.mp4"
fi
