#!/usr/bin/env bash
# Usage: bash tools/p11_herd/record.sh NEW_BATCH [smoke]
set -euo pipefail
cd "$(dirname "$0")"
batch=${1:?new batch name}
[[ $batch =~ ^[a-zA-Z0-9_-]+$ ]]
base=/dev/shm/herd/film
mkdir -p "$base"
out="$base/$batch"
mkdir "$out"
echo "$out"
exec >"$out/commands.log" 2>&1
trap 'rc=$?; if [[ ${xpid:-} ]]; then kill "$xpid" || :; wait "$xpid" || :; fi; echo "$rc" > "$out/status"' EXIT
set -x
mkdir "$out"/{home,tmp,source}
export HOME="$out/home" TMPDIR="$out/tmp" LC_ALL=C LP_NUM_THREADS=2 OPENBLAS_NUM_THREADS=1
export GODOT=${GODOT:-/workspace/toolchains/godot/godot-4.7.2-gunman-sd1/godot-linux-x86_64}
xvfb=${XVFB:-$(command -v Xvfb || echo /tmp/x46/usr/bin/Xvfb)}
"$xvfb" -displayfd 3 -screen 0 3840x2160x24 -nolisten tcp 3>"$out/display" >"$out/xvfb.log" 2>&1 &
xpid=$!
for i in {1..100}; do
    [[ ! -s "$out/display" ]] || break
    sleep .05
done
[[ -s "$out/display" ]]
export DISPLAY=":$(cat "$out/display")"
config=(*.gd run.sh record.sh film_check.py check_coin.py check_parity.py)
routes=(pan ride low back)
if [[ ${2:-} == smoke ]]; then
    routes=(pan smoke)
    echo '{"ticks":150,"port":2,"inputs":[[20,-1],[60,-1,true,1,0],[80,-1,false]]}' >"$out/source/smoke.json"
else
    config+=(ride.json low.json back.json)
fi
cp "${config[@]}" "$out/source/"
git rev-parse HEAD >"$out/commit"
sha256sum "${config[@]}" "$GODOT" "$xvfb" >"$out/before.sha256"
"$GODOT" --version >"$out/engine"
ffmpeg -version >"$out/ffmpeg"
# Freeze the tool layer, preserving run.sh's project-relative layout.
mkdir -p "$out/work/tools"
ln -s "$out/source" "$out/work/tools/p11_herd"
ln -s "$(realpath ../../production)" "$out/work/production"
runner="$out/work/tools/p11_herd/run.sh"
record_view() {
    local r=$1
    dir="$out/$r"
    mkdir "$dir"
    args=("archive=$dir/staged.sha256" "log=$dir/ticks.jsonl" "draws=$dir/draw.csv")
    case "$r" in
        pan) args+=(port=2 pan=1 ticks=8 "still=$dir/panorama.png");;
        back) args+=("route=$out/source/$r.json" "movie=$dir/original.avi" claimed=1);;
        *) args+=("route=$out/source/$r.json" "movie=$dir/original.avi");;
    esac
    timeout 1800 bash "$runner" "${args[@]}" >"$dir/game.log" 2>&1
    grep -q '^P11 ' "$dir/game.log"
    ! grep -E 'SCRIPT ERROR|ERROR:' "$dir/game.log" || exit 1
}
pids=()
for route in "${routes[@]}"; do
    record_view "$route" &
    pids+=("$!")
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=$?; done
((status == 0))
for dir in "${routes[@]}"; do cmp "$out/pan/staged.sha256" "$out/$dir/staged.sha256"; done
(cd "$out/source"; sha256sum "${config[@]}" "$GODOT" "$xvfb") >"$out/after.sha256"
sha256sum "${config[@]}" "$GODOT" "$xvfb" >"$out/worktree-after.sha256"
cmp "$out/before.sha256" "$out/after.sha256"
cmp "$out/before.sha256" "$out/worktree-after.sha256"
(cd "$out"; sha256sum source/* before.sha256 after.sha256 worktree-after.sha256 engine commit ffmpeg */staged.sha256 */ticks.jsonl */game.log */draw.csv */*.avi pan/panorama.png >source.sha256)
if [[ ${2:-} != smoke ]]; then
    python -B "$out/source/check_parity.py" "$out" ../../docs/project/worklines/plains_herd/g3.zip >"$out/parity.json"
    (cd "$out"; sha256sum parity.json >>source.sha256)
fi
python -B "$out/source/film_check.py" "$out"
(cd "$out"; sha256sum -c source.sha256; cd media; sha256sum -c SHA256SUMS)
echo COMPLETE
