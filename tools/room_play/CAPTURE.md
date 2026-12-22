# M12.5 三房原速对照复录

在本次送审版本的仓库根目录，用同一 Bash 终端顺序执行。需要 Linux、Git、tar、unzip、Python 3.11+ 与 Pillow、Godot 4.7.2、X11/OpenGL 3、Mesa、FFmpeg 7.1（含 libx264）和 ffprobe。无桌面时先用 `xvfb-run -a -s "-screen 0 1280x720x24" bash` 开终端。本轮用 llvmpipe，60 Hz 固定步长，每两个逻辑刻度拍一帧，无音轨。使用脚本按键及专用平滑跟随镜头，未验证手操镜头、手机或战役存档。

## 锁定旧版并重新录制

`replay.py` 不带参数时核对两份原包 SHA-256 和各自的内部清单。先验原包，后在单独工作副本上只替换西下的 `game/m2/detail.gd`。保留原包、原哈希及历史回执。工作目录只取录制脚本，不展开旧回执，确保只生成一份本轮回执。

```bash
set -euo pipefail
umask 077
: "${DISPLAY:?需要可用的 X11 显示器}"
export R="$(mktemp -d)"
echo "$R"
mkdir "$R"/{tmp,qa,media,before,verified}
export TMPDIR="$R/tmp" PYTHONDONTWRITEBYTECODE=1 GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
A=docs/project/worklines/plains_m12
python3 tools/room_play/replay.py
sha256sum "$A"/{opening,p02-west}.zip > "$R/qa/archives.sha"
B="$R/before"
BASE=236f01ac31eeceae891f859624385a62cb67c76b
test "$(git rev-parse "$BASE:production")" = 16b921b0515144a377e49c8804b2dec828793bba
mkdir "$B"/{game,media,import-home}
git archive "$BASE:production" | tar -xf - -C "$B/game"
unzip -q "$A/opening.zip" 'game/*' 'one/*' 'two/*' 'three/*' 'chain/*' 'capture/*.py' -d "$B"
sha256sum "$B/game/m2/detail.gd" > "$R/qa/detail-original.sha"
unzip -qo "$A/p02-west.zip" game/m2/detail.gd -d "$B"
sha256sum "$B/game/m2/detail.gd" > "$R/qa/detail-west.sha"
HOME="$B/import-home" godot --headless --path "$B/game" --import > "$B/import.log" 2>&1
(
  export R="$B"
  C="$R/capture"
  for room in one two three
  do
    python3 "$C/record.py" "$room" | tee "$R/$room.log"
    python3 "$C/encode.py" "$room" "$C/$room"-movie-* | tee -a "$R/$room.log"
  done
  python3 "$C/receipt.py" "$C"/{one,two,three}-video-* | tee "$R/receipt.log"
)
python3 tools/room_play/capture.py "$R" --before-only
```

旧版从 wake、left、p02 分别启动三个独立进程。P01 使用 `one/main.json`，P02、P03 按 `chain/*.keys.json` 回放，用各自的 `*.args.json` 传入上房末态。归档脚本按参考轨迹生成每个刻度的相机中心，并核对运行文件、完整轨迹、输入和原始 JPEG 摘要。保留 `before/capture`、`before/media` 及原路径，记录内含绝对路径。三段样本分别为 517、325、402 帧。

两份归档都没有完整母片。历史 `reuse_one.py` 依赖旧机器上的 P01 原件和完整校验链，本流程直接重录 P01。旧 MP4 或历史回执不能替代 JPEG 序列，西下覆盖前的 P02 也不能复用。

## 在 production 单进程过三房

先导入本轮工程。使用同一批旧版机位，按 P01、P02、P03 依次连接全部 2,488 个中心。按键取自 `replay.references()["chain"]`，从 P01 醒来开始，过门时由游戏交接状态。运行前记录三房脚本、房源和改动依赖的 SHA-256。

```bash
V="$R/verified"
mkdir "$V"/{raw,home} "$R/import-home"
HOME="$R/import-home" godot --headless --path production --import > "$R/qa/import.log" 2>&1
PYTHONPATH=tools/room_play python3 - <<'PY'
import json, os
from pathlib import Path
import replay

root = Path(os.environ["R"])
out = root / "verified"
case = replay.references()["chain"]
replay.write(out / "chain.keys.json", case.keys)
camera = []
for tag in replay.ROOMS:
    source, = (root / "before/capture").glob(f"{tag}-movie-*/camera.json")
    camera.extend(json.loads(source.read_bytes()))
assert len(camera) == len(case.rows) == 2488
(out / "camera.json").write_text(json.dumps(camera))
PY
(
  cd production
  find game/room_play -name '*.gd' | LC_ALL=C sort | xargs sha256sum
  sha256sum rooms/play/P0{1,2,3}.json game/enemies/behaviors/enemy_attack_behavior.gd \
    game/enemies/enemy_actor.gd game/platform/input/input_router.gd
) > "$V/runtime.sha"
status=0
HOME="$V/home" godot --path production --fixed-fps 60 --display-driver x11 \
  --rendering-driver opengl3 --audio-driver Dummy --disable-vsync --resolution 800x450 \
  --script res://game/room_play/run.gd -- P01 wake "$V/chain.keys.json" "$V/chain.json" \
  chain capture "frames=$V/raw" "camera=$V/camera.json" step=2 > "$V/game.log" 2>&1 || status=$?
echo "$status" > "$V/exit"
test "$status" = 0
test -s "$V/chain.json"
(cd production && sha256sum --quiet -c "$V/runtime.sha")
sha256sum --quiet -c "$R/qa/archives.sha"
python3 tools/room_play/capture.py "$R" --after-dir "$V"
```

## 核对输出与复用范围

- `media/before.mp4` 为三段硬切，`after.mp4` 为一条连续实录，均为 800×450。`compare.mp4` 从两路原始 JPEG 直接上下排列，旧在上、新在下，800×900。`poster.jpg` 取自对照片第 0 帧。三片均为 30 fps、1,244 帧、41.4667 秒，房间首帧为 0、517、842，时间为 0、17.2333、28.0667 秒。
- 保留 `qa/capture-before.json`、`qa/capture.json`、`verified` 与所有原件。核对 `complete`、逐帧时间戳、最低 PSNR、文件哈希及两路 JPEG 不同的帧号。压缩器、引擎或平台差异可能影响字节结果，不能把复录文件当作原始送审件。
- `--before-only` 可省略，最后一步会补做旧片。分步执行限同一轮、同一份旧回执及原始序列，第二步按已存摘要复用旧片。换版另建目录。中断、缺帧或出现 Godot 报错时保留失败目录，勿拼入其他轮次的帧。只在同轮原件和来源仍有效时单独重做转码，先移存失败输出，脚本不覆盖成片。
