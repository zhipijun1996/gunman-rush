# P08 试玩采集

在仓库根目录启动，需完整 production 资源、Godot 4.7.2、Python 3.11+ 和 Pillow。X11 取景另需 OpenGL 3 与带 libx264 的 FFmpeg 7、ffprobe。无桌面时先用 `xvfb-run -a -s "-screen 0 3200x1900x24" bash` 开终端。仅无头回放可省去 X11 与转码工具。无需 build 目录或个人存档。

## 首访与回镇

以下 Bash 命令在同一终端依次执行。自动新建隔离目录，复跑时重新生成工作目录。使用已归档的版本时，把 `manifest` 指向其 source.sha256。下例自行生成当前检出的局部源清单，覆盖试玩程序、采集器与房间文档。

```bash
set -euo pipefail
umask 077
here=tools/room_play/p08
work="$(mktemp -d)"
echo "$work"
export LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=3 PYTHONDONTWRITEBYTECODE=1
export HOME="$work/home" XDG_CACHE_HOME="$work/cache"
unset XDG_CONFIG_HOME XDG_DATA_HOME
mkdir -p "$HOME" "$XDG_CACHE_HOME"
godot --version
godot --headless --path production --import >"$work/import.log" 2>&1
manifest="$work/source.sha256"
find production/game/room_play production/rooms "$here" -type f \
  \( -name '*.gd' -o -name '*.py' -o -name '*.keys' -o -name '*.json' \) \
  -print0 | sort -z | xargs -0 sha256sum > "$manifest"
python3 "$here/capture.py" "$work/sync" "$here/first.keys" --headless --source "$manifest"
python3 "$here/capture.py" "$work/first" "$here/first.keys" --source "$manifest" \
  --compare "$work/sync/trace.json" \
  --samples 0,110,152,228,274,390,462,654,694,754,788,842,876,902,960,996,1050,1110,1140,1226,1298,1356,1428,1540,1620,1724,1762,1828,1888
python3 "$here/capture.py" "$work/map" panorama --source "$manifest"
```

主片从 P08 d007 直接起步，不含上一房的战斗。脚本在面包筐旁停步，向米拉问路，乘北台跳入 P12，经 d016 返回，下楼至饭凳触控休息。整图从同一入口出发，隐藏 HUD，单独用固定机位拍 2850×1750。

## 西口双向和东南对照

在前述环境中用原生测试生成两个独立前置档。若已有本版档，可省略对应测试，直接调整文件路径。槽名由档案的 profile_id 决定，传入的存档按原槽名复制进各自的隔离 HOME。西片档由 P06 经 P07 两波确认战果后进镇并折返得到。后期档仅作检修对照，预设检修、四位居民、W 和东闸等条件，另由测试主动与米拉交谈。对照只在 P08 本侧行走，不证明正常游玩解锁或邻房接通。

```bash
GUNMAN_REVIEW_ARRIVAL_P07="$work/cleared.json" godot --headless --path production \
  --fixed-fps 60 --script res://tests/room_play_p08_seams.gd
GUNMAN_REVIEW_ARRIVAL_P08="$work/later.json" godot --headless --path production \
  --fixed-fps 60 --script res://tests/room_play_p08.gd
read_p08_profile_id() {
  python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["profile_id"])' "$1"
}
west=(--room P07 --edge d007 --save "$work/cleared.json" --slot "$(read_p08_profile_id "$work/cleared.json")")
python3 "$here/capture.py" "$work/west-check" "$here/west.keys" "${west[@]}" --headless --source "$manifest"
python3 "$here/capture.py" "$work/west" "$here/west.keys" "${west[@]}" --source "$manifest" \
  --compare "$work/west-check/trace.json" --samples 74,102,154,204,228,270
paired=(--stills --samples 394,554,690,1170,1308,1450,1554,1740,1806,1900 --source "$manifest")
python3 "$here/capture.py" "$work/closed" "$here/side.keys" "${paired[@]}"
python3 "$here/capture.py" "$work/late" "$here/side.keys" "${paired[@]}" \
  --save "$work/later.json" --slot "$(read_p08_profile_id "$work/later.json")"
for run in sync first map west-check west closed late; do
  (cd "$work/$run" && sha256sum -c capture.sha256)
done
```

## 输入和核验

沿用统一试玩宿主和物理控制器，默认 seed 86、无槽。每段为 `[持续刻度,"按键"]`。每秒 60 刻度，R/L 水平、U/S 上下方向、J 按住跳、D 穿透、E 交互、F 开火，可传方向如 `[1,"RF",0,1]`。菜单出现后用 `[60,"@按钮原文"]` 或 `[60,"@#town_arrival"]` 点击当前可见按钮，下一刻度松开，其余时间等待。用 `[12,"@收起"]` 关闭。饭凳旁 `[68,"E"]` 打开原生装配页，`[240,"@休息并恢复"]` 触控确认并等待演出。菜单暂停时间计入影片。

原速跟随画面 1280×720，每两刻度采一帧，JPEG 流式转 H.264，30 fps，无音轨。保留 stills 中的抽样原帧。视频模式的 `--samples` 按刻度指定原图，奇数取前一帧；`--stills` 只渲染指定刻度，无视频。trace.json 逐刻度记录坐标、镜头、剧情、收据和菜单，rest_phase、town_return、shutter 分别记录休息阶段、回访和闸门碰撞。capture.log 留存命令、输入摘要、时码和核验结果。用 `--source` 在运行前后核对源文件，用 `--compare` 逐刻度核对基线。独立并跑时可在两份 trace.json 生成后另行比对。以 capture.sha256 和日志 COMPLETE 同在的无报错目录为完整结果，失败重录换目录。
