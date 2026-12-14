#!/usr/bin/env bash
# Run from repository root with the matching Godot Web export templates installed.
set -euo pipefail
out="$(realpath -m "${1:?pass an output directory}")"
src=tools/room_review/mobile
mkdir -p "$out"
d="$(mktemp -d)"
trap 'rm -rf "$d"' EXIT
cp -a production/. "$d/"
sed '/export_path/,$d;s/"Android"/"Web"/g' production/export_presets.cfg >"$d/export_presets.cfg"
printf '\n[preset.0.options]\nvariant/thread_support=false\nhtml/canvas_resize_policy=2\nhtml/focus_canvas_on_start=true\n' >>"$d/export_presets.cfg"
# Export the unmodified title and persistent save path before adding review controls.
if [[ ${2:-} == --pages ]]; then
  bash tools/godot.sh --headless --path "$d" --import
  bash tools/godot.sh --headless --path "$d" --export-release Web "$out/index.html"
  test -s "$out/index.pck"
  printf '%s\n' "${GITHUB_SHA:-$(git rev-parse HEAD)}" > "$out/version.txt"
  out="$out/review"
fi
mkdir -p "$out/play"
shell="$d/game/application/world_shell.gd"
sed -i '0,/^\s*show_title()$/s//&\n\t_review_start.call_deferred()/' "$shell"
cat "$src/preview.gd.inc" >> "$shell"
sed -i 's/storage.configure_world()/storage.configure_world("user:\/\/review.json", false, "review")/' "$shell"
bash tools/godot.sh --headless --path "$d" --export-release Web "$out/play/index.html"
test -s "$out/play/index.pck"
sed -i "/<body>/r $src/controls.html" "$out/play/index.html"
# An evidence page can replace the launcher without coupling media to the game.
if [[ ! -e "$out/index.html" ]]; then
  cat > "$out/index.html" <<'HTML'
<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>风铃平原 · 快速试玩</title>
<style>body{background:#102123;color:#fff0cd;margin:2em;font:17px/1.7 system-ui}a{display:block;color:#ffd188;padding:10px}</style>
<h2>风铃平原 · 快速试玩</h2>
<p>横屏操作。顶部点房号切换或重试，进度不保留。</p>
<a href="play/?room=P02">P02 巡逻怪</a><a href="play/?room=P03">P03 哨兵</a>
<a href="play/?room=P09">P09 开闩</a><a href="play/?room=P08">P08 闭锁</a>
<a href="play/?room=F08">F08 开闩</a><a href="play/?room=P01">P01 闭锁</a></html>
HTML
fi
