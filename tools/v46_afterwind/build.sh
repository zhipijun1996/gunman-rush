#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out=$(realpath -m "${1:?outside build directory}")
g=(bash ../../tools/godot.sh)
if [ -n "${GODOT:-}" ];then g=("$GODOT");fi
mkdir -p "$out/web" "$out/project"
export XDG_DATA_HOME="$out/home" GUNMAN_DATA_HOME="$out/home"
if [ ! -f "$out/project/project.godot" ];then cp -a ../../production/. "$out/project/";fi
cp -r bell "$out/project/"
p="$out/project"
sed -i -e 's#res://game/application/world_shell.tscn#res://bell/main.tscn#' -e 's/^config\/name=.*/config\/name="Afterwind"/' -e 's/^enabled=PackedStringArray.*/enabled=PackedStringArray()/' "$p/project.godot"
"${g[@]}" --headless --path "$p" --import >"$out/import.log" 2>&1
if [ -n "${WEB_TEMPLATE:-}" ];then
 python3 bundle.py "$p" "$WEB_TEMPLATE"
 "${g[@]}" --headless --path "$p" --export-release AfterwindWeb "$out/web/index.html" >"$out/export.log" 2>&1
 ls -lh "$out"/web/index.{pck,wasm}
 for branch in high low;do
  WIND_TEST=$branch "${g[@]}" --headless --path "$out/web" --main-pack "$out/web/index.pck" --fixed-fps 60 --quit-after 4400 >"$out/pack-$branch.log" 2>&1
  grep "AFTERWIND $branch ok=true" "$out/pack-$branch.log"
 done
fi
