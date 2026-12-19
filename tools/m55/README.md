# M55 · P06 实机采集复现

本轮采用两份装配。归巢沿用 `339c0da1651cb9b875eb957bf168b9133ac7a573` 的原片。甲虫旧片出现一拍空踩，仅留作对照，修正后在 `61896db088ddaf3f75e39e93ebae8587a5f81a2c` 按同一路线复拍。

归巢开录时 HEAD 仍指向 `107c4719c`，工作区已装配完成。`verify_source.py` 直接读取对应提交的 Git 对象，对照开录前 `before.sha256`，`production/` 与 `tools/m5/rescue.json` 合计 3,633 项路径及内容完全一致。各段开录、收录摘要分别相同，见各自 `verified.txt`、`after.sha256` 和空的 `changes.diff`。

## 在空输出目录复拍

从带本目录的仓库根目录运行。使用 Linux、Git、Bash、GNU coreutils、Xvfb 与 Mesa GL 兼容模式，预留可写的 `/dev/shm`。原环境用 Python 3.12.14、NumPy 2.3.5、Pillow 13.0.0 和 FFmpeg / ffprobe 7.1.5（libx264、AAC）。`tools/godot.sh` 需能定位 `godot-4.7.2-gunman-sd1`，引擎二进制 SHA-256 为 `eeaec2b65dc3234168be1e1cbcc89731514bbb78dfb2c1b502920c50830a0638`。若已有 X11 显示器 `:187`，跳过启动 Xvfb 一行。脚本内固定 `LP_NUM_THREADS=2`。

```bash
set -euo pipefail
base=339c0da1651cb9b875eb957bf168b9133ac7a573
fix=61896db088ddaf3f75e39e93ebae8587a5f81a2c
work=$(mktemp -d "$(dirname "$PWD")/m55-replay.XXXXXXXX")
git worktree add --detach "$work" "$base"
cp -r tools/m55 "$work/tools/"
cd "$work"
Xvfb :187 -screen 0 1600x960x24 -nolisten tcp &
bash tools/godot.sh --identity-json
bash tools/godot.sh --headless --path production --import

bash tools/m55/capture.sh nest take2 1450
out=build/m55
python3 tools/m55/verify_source.py "$base" "$out/take2/nest"
python3 tools/m55/render.py "$out/take2/nest" 1470 2118
cp "$out/anonA/08.jpg" "$out/media/reunion.jpg"

git switch --detach "$fix"
bash tools/godot.sh --headless --path production --import
bash tools/m55/capture.sh beetle revision/take3 52
python3 tools/m55/verify_source.py "$fix" "$out/revision/take3/beetle"
python3 tools/m55/render.py "$out/revision/take3/beetle" 60 668 126,180,206,242,260,292,322,354,396,408,446,478,524,562,626 206
for dir in "$out/take2/nest" "$out/revision/take3/beetle"; do
    avi=$(cat "$dir/avi")
    cp "$avi" "$dir/movie.avi"
    cmp "$avi" "$dir/movie.avi"
done
```

`capture.gd` 继承 `production/tests/m5/take.gd`，回放 `nest.json`、`beetle.json` 的触控输入，各用独立新存档，经 WorldShell 测试入口进入 P06。沿用默认跟随镜头、HUD 和游戏原声。Movie Maker 预跑期关闭绘制，保留 AVI 全程音频。转码脚本检查时间戳、关键帧和音轨相关性，输出 H.264 / AAC、海报与两组各 15 张采样图。完整命令和检查结果见各段 `render/commands.log`、`render/review.json`，位置与余额见 `trace.csv`。

## 归巢复用依据

`61896db08` 在采集范围内仅变动甲虫行为及单测。用同一引擎、同一输入在该提交无头回放，2,136 个 tick 的房间、位置、生命、余额、镜头中心、缩放、轴向和帧号等 11 列逐项一致，19 条事件完全一致，仅排除运行耗时 `ms`。见 `build/m55/revision/replay/comparison.json` 及同目录 `compare.py`。这能核对路线与事件时序，未比较新版本归巢的像素和音频。复拍后可接着运行下列核对。

```bash
replay="$PWD/$out/revision/replay/nest"
mkdir -p "$replay"
cp tools/m55/nest.json "$replay/route.json"
LP_NUM_THREADS=2 M5_OUT="$replay" M5_ROOM=P06 M5_MODE=nest DRAW_TICK=3000 \
  GUNMAN_DATA_HOME="$replay/data" bash tools/godot.sh --path production --headless \
  --fixed-fps 30 --resolution 1280x720 --quit-after 3600 \
  --script "$PWD/tools/m55/capture.gd" > "$replay/log" 2>&1
diff <(cut -d, -f1-10,12 "$out/take2/nest/trace.csv") <(cut -d, -f1-10,12 "$replay/trace.csv")
diff <(grep '^EVENT ' "$out/take2/nest/log") <(grep '^EVENT ' "$replay/log")
```

## 封存片段

以下路径相对 `build/m55/`。AVI 原件已从清单记录的临时路径逐字节核对归档。SHA-256 用于识别本轮材料，重新渲染可能产生不同字节。时码从零起、左闭右开，物理输入 60 Hz，画面 1280×720、30 fps，音频 48 kHz 双声道。各段原速连续，无内部剪切。

| 片段 | 输入 tick | AVI 帧 | AVI 秒 | MP4 时长 |
| --- | --- | --- | --- | --- |
| 归巢 | [1470, 2118) | [865, 1189) | [28.8333, 39.6333) | 324 帧，10.8 秒 |
| 甲虫 | [60, 668) | [160, 464) | [5.3333, 15.4667) | 304 帧，10.1333 秒 |

```text
d3123824b43de6a1bf3ceff0595349f9a2f7e355d73f2ef2dfc811f6064e5746  take2/nest/movie.avi
fe2d291207125bf59ff694a94af3b87b5b2fa713486e4bac12c1126b6910a62c  media/nest.mp4
7d583f968e81f333b6d49754991589dce70cf7427a87f8e7cccae885d2a9ff10  revision/take3/beetle/movie.avi
8f610cef414fcdb35d268a7bbc5419276279a142cb5861074b3525e6fdcb3d2d  revision/media/beetle.mp4

# 已停用的甲虫旧片
c2b68e47d28807a40e6718508275263dbc9b61f23a85fad0c77f2699b15eb3d8  take2/beetle/movie.avi
d8081510d757475037d2b01a65b3e8bdf799e5f0c3717c33abc2987697134f4d  media/beetle.mp4
```

归巢 tick 1903 喷出五枚，1934、1944、1951 各收一枚，2031 起右移，2032、2043 收齐。

甲虫落底时，旧片第 173–175 帧脚部越过画面下沿，见 `take2/beetle/render/bottom.png`。复拍同一段，第 173、174 帧脚部出画，第 175 帧已回到画面内，壳面一直可见。三帧对照见 `revision/take3/beetle/feet.png`，原尺寸上下文见同目录 `bottom.png`。盲审抽帧采用 `anonA/` 和 `revision/anonB/`。

两段仅证明脚本路线下的本次游玩，未覆盖旧存档迁移、读档续玩或真人触控。桌面离线录制的固定帧率无法证明手机性能、延迟或流畅度。
