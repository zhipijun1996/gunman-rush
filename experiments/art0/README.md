# 借背跃峰 · ART.0 整房实验

本目录只用于评审一个 2950 × 1700 的独立原型。创意与美术方向均待复核。原型沿用 production 中的 PlayerMotor、输入路由和触控组件，进入任一出口即结束这一趟。它不接通世界、相邻房间或正式存档。

## 本地复现

在安装仓库指定版本的 Godot 后，从仓库根目录运行。首次 stage 会把 production 复制到 build/art0/project 并链接本实验目录。已有副本时跳过此步。如需同步新版 production，先移走旧副本再重新 stage。

```bash
experiments/art0/run.sh stage
experiments/art0/run.sh play
experiments/art0/run.sh check forward
python3 experiments/art0/sketch.py >build/art0/room.svg
```

手机横屏。左侧移动，右侧瞄准后松开反冲。向下加跳跃可穿过薄台。键鼠用 A、D 和空格，S 加空格下穿，鼠标左右键分别控制反冲和钩索。1–4 选择入口，R 重试，Tab 切换回访能力。③、④测试出生点自动开启回访能力。

## 证据

`layout.json` 是实机碰撞、全景和简图共用的坐标源。路线意图与限制见 [layout.md](layout.md)。测试回放只向控制器提供输入，用落点、物品状态及出口核对结果。无头测试不能说明初见玩家会理解兽背、发现支路或喜欢这个房间。

```bash
for route in forward reverse reward recovery recovery_left wall hook down hook_back ground brush brush_run edge slope no_hook pit pit_back; do
  experiments/art0/run.sh check "$route" || exit 1
done
bash tools/godot.sh --headless --path build/art0/project --fixed-fps 60 --script res://art0/controls_test.gd
```

录制需要 X11 显示环境、OpenGL 兼容渲染和 FFmpeg。输出默认写入 build/art0/evidence。全景取自 Godot 正交相机，录像为 60 Hz 物理步进、30 fps 实时长回放。无声音与触屏覆盖层。

```bash
experiments/art0/run.sh atlas
experiments/art0/run.sh film forward
```
