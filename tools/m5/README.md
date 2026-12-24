# 晨潮与双波连战的录制和试玩

从仓库根目录运行。使用 `config/toolchain.json` 锁定的 Godot、Linux X11、Python 3.11+、FFmpeg（含 ffprobe、libx264 和 WebP）、ImageMagick 的 convert 及 Node.js 22+。在新工作区用 `python3 tools/setup_environment.py --godot-only` 安装编辑器和完整导出模板。已有对应安装时沿用其 `GUNMAN_TOOLCHAIN_ROOT` 和 `GUNMAN_DATA_HOME`。

## 桌面实录

`production/tests/m5/entry.gd` 从正式 WorldShell 建立独立测试存档，在 P01 取枪。随后送到目标房间的入口，`take.gd` 对真实触控控件重放输入。录制 P07 时先进入 P06 东侧，再走过 d006，等 P07 落地后开始主路线。录制 P06 时从 d005 落地开始。两条录像分开录制，均保留游戏声音和跟随镜头。

|房间|输入文件|路线|物理步|交付帧数|时长|
|---|---|---|---:|---:|---:|
|P06|[rescue.json](rescue.json)|东铃、折桥、西铃、起帆、归巢、回 P05|2238|1119|37.30 秒|
|P07|[show.json](../../experiments/arena7/show.json)|两波战斗、东台确认、35 金、进 P08|1404|702|23.40 秒|

片内 HUD 沿用世界目录房名。审阅页的「晨潮」对应 P06「坡腰回升」，「双波连战」对应 P07。房源可按 `trace.csv` 的 `room` 列、起点和出口复核。

`take.sh` 会重写同房同模式的输出。保留旧版时先将对应的 `build/m5/P06-film` 或 `P07-film` 整个目录改名，并另存旧 MP4、截图与校验值。每次使用同一提交中的脚本、游戏和路线。下例复用已运行的 X11 显示器，环境无桌面时可另开 `Xvfb :187 -screen 0 1600x960x24 -nolisten tcp -noreset`。

```bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:187}" LP_NUM_THREADS=2
bash tools/godot.sh --identity-json
bash tools/godot.sh --headless --path production --import
bash tools/m5/take.sh P06 film
bash tools/m5/take.sh P07 film
```

每个 `build/m5/房号-film/` 存放 `route.json`、`trace.csv`、`log` 和 Godot Movie Maker 原片 `full.avi`。先核对 `M5 END` 的目的房，再检查 `trace.csv` 的房间、坐标、生命、金币和镜头变化。只复测触控路线可把 `film` 换成 `sim`，它使用无画面的 60 Hz 固定步运行，另存 `-sim` 目录。录制与模拟每次绘制之间的物理步数不同，使用各自的轨迹核对切换。

## 全景和编码

P06 的全景使用起点，P07 的全景在第二波三名敌人实际入场后拍摄。两者都暂停、隐藏界面并改用独立相机。主录像和跟随截图保持玩法相机。

```bash
bash tools/m5/take.sh P06 atlas
mkdir -p build/m5/p07-overview
P07_REPLAY_OUTPUT="$PWD/build/m5/p07-overview" bash tools/godot.sh \
  --path production --display-driver x11 --rendering-method gl_compatibility \
  --resolution 1280x720 --audio-driver Dummy --disable-vsync --fixed-fps 60 \
  --script res://tests/p07_arena_overview.gd
mkdir -p build/m5/review
for room in P06 P07; do
  bash tools/m5/render.sh "$room" build/m5/review | tee "build/m5/$room-encode.log"
done
```

`render.sh` 按首条轨迹的 `frame / 30` 定位原片起点，保留连续的 `物理步数 / 60` 秒。开头准备和结尾释放不在交付段内。以原片时间轴为准，日志里触发输入的 `M5 START` 与首次采样可能隔一帧。P07 的首尾物理采样可能各占一帧的一半，时间窗按路线总步数计算。

- 原片为 1280×720 MJPEG 与 48 kHz 双声道 PCM。交付采用 H.264 和 AAC，原混音统一增益 +4 dB，无补配、重排或变速。脚本输出峰值、均值、帧数与 SHA-256。
- 跟随截图从交付 MP4 提取。P06 取 1、9、20、28.6 秒。P07 取 1、6、13、21 秒。脚本也更新 `docs/project/worklines/room_rebuild/rooms/` 下对应的 768×432 精简录像和第 3 张截图。
- 核对重录时可用下列命令比较同一录制模式的轨迹。只略过墙钟耗时 `ms`。即使路线相同，粒子或局部动画也可能变化。需要查明片源时按上述时间窗逐帧对齐，比较有差异的像素和解码后的音频。

```bash
for room in P06 P07; do
  diff -u <(cut -d, -f1-10,12 "build/m5/$room-before-hud/trace.csv") \
          <(cut -d, -f1-10,12 "build/m5/$room-film/trace.csv")
done
```

## Web 试玩和审阅页交接

确认 `GUNMAN_DATA_HOME` 指向含有完整 `godot/export_templates/` 的数据目录。本机模板也可位于 `$PWD/build/art0/user`。脚本会校验锁定的模板哈希。只需在隔离副本内切换入口，正式工程继续使用原启动场景。

```bash
export GUNMAN_DATA_HOME="${GUNMAN_DATA_HOME:-${GUNMAN_TOOLCHAIN_ROOT:-$PWD/../toolchains}/user-data/godot-4.7.2-gunman-sd1}"
# 如使用本机预装的完整模板，可改为 export GUNMAN_DATA_HOME="$PWD/build/art0/user"
python3 tools/m5/web.py
node tools/m5/web_verify.mjs
cp tools/m5/index.html build/m5/review/index.html
# 交接时使用一套完整的新分片。已有 play 目录时先另存旧版。
test ! -e build/m5/review/play
cp -aT build/m5/web-dist build/m5/review/play
diff -qr build/m5/web-dist build/m5/review/play
manifest="$PWD/build/m5/review.sha256"
(cd build/m5/review && sha256sum index.html P0[67]* play/*) > "$manifest"
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/m5/review
```

`web.py` 会替换本次 `build/m5/web-dist`。它校验单线程模板、分片还原结果及桌面 Godot 装载导出包时的两个入口。日志与导出前的文件清单在 `build/m5/web-logs/`。Node 测试模拟 DOM 与运行时，检查下载、解压、Wasm 验证、传参以及失败重试。真机仍须通过 HTTPS 打开，核查触控、横屏、声音、退后台与恢复。页面用 WebGL 2 和浏览器的 gzip 流式解压，首次启动下载量随素材变动。Web 直达 P07 从 d006 出生点起步，录像从实走接缝后的落点起步。

交接时将 `DIST` 设为站点的空白输出目录，并在仓库根目录执行以下命令。

```bash
cp -a build/m5/review/. "${DIST:?set DIST first}/"
(cd "$DIST" && sha256sum -c "$manifest")
```

保留 `play/` 下同一批次的 JS、音频工作线程文件、分片、封面、清单与入口文件。静态托管原样提供 `.bin`，由页面负责解压。查看 `/?room=P06`、`/?room=P07`、`/?room=P06&view=map` 及 `/play/?room=P07`。交付目录不包含 AVI、独立存档或测试日志。

## 性能口径

物理步率 60 Hz，Movie Maker 以游戏时间每秒输出 30 帧。桌面录制使用固定时间步，软件渲染和编码可能耗时数倍于片长。轨迹中的 `ms` 是相邻物理采样的墙钟时间，同一画面的两个步长常一长一短。它包含渲染、编码、加载和机器并发开销。移动端流畅度需要在目标设备上关闭固定帧率与录制，另测实际帧时间、内存和加载耗时。
