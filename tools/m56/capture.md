# P06 连续实录

在仓库根目录执行。需要 Linux、Xvfb :187、Godot 项目缓存、FFmpeg、Python 3.11+、NumPy 与 Pillow。使用新批号和空的 media、anon 位置。将 REV 设为采集对应的 Git 提交。首次提交后允许复核先前录制的完全相同的生产源码。

```bash
batch=take1
REV=$(git rev-parse HEAD)
bash tools/m56/capture.sh "$batch" probe
bash tools/m56/capture.sh "$batch" atlas
bash tools/m56/capture.sh "$batch" beetle
base="build/m56/capture/$batch"
python3 tools/m55/verify_source.py "$REV" "$base"/{beetle,atlas}
python3 tools/m56/render.py "$base/beetle"
```

- probe 只复核路线和触屏事件。atlas 使用独立存档输出整房原图。beetle 使用 Godot Movie Maker，保留默认跟随镜头、HUD 和原声。每个入口都独立创建存档。P06 南口 d005，已取得 P01 初始枪，无装备，满血。
- 从 `tests/m5/take.gd` 复用触屏输入，60 Hz 物理步，每两步输出一帧。前置加载期间关闭绘制，第一步输入后开启。无人工操作或真机实测。以 trace.csv 的第 0 步为基准，取 [98, 698) 连续 10 秒，不剪内部动作。按 CUE 输出的引擎帧记录事件时码，前后帧的可见反应可有一帧差。
- 原件 `movie.avi` 链接到 /dev/shm。重启前需一并保存链接目标。按 before.sha256、after.sha256、verified.txt 复核来源，按 commands.log、replay、identity.json、route.json 与 trace.csv 复核输入和环境。试跑失败时改用新批号，保留原目录。仅在原件核验无误且后处理失败时，将失败的 render 与对应的部分输出另行归档后单独重转。
- `beetle/render/review.json` 包含时码、输入、帧抽样、摘要及音画检查。交付的 MP4、首帧海报位于 build/m56/media，顺序盲审帧独立位于 build/m56/anon。整房图、日志、事件名与时码均不放入盲审目录。
