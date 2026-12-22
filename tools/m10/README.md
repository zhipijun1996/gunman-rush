# 区域首创、复验与派工

从仓库根目录运行。区域总监用 `python3 tools/m10/region.py check` 对齐现有世界和旅程。总监内部规划在 score.json。每段 path 是实有接缝的示意走法，不证明玩家能力、剧情或单向通行条件。原图沿用 M9 的门与锁。决策由用户给，候选方向不能派给首创。派工方法见 [区域创作](../../docs/project/region_creation.md)。

## 独立机制场

需要 Python 3.11、Godot 4.7.2 和临时目录约 500 MB。运行 `python3 tools/m10/replay.py`。它将 production 复制到临时目录，单独导入，复用玩家、射击、碰撞与伤害逻辑。lab 本身不进正式资源扫描。每段载入独立场景，60 Hz 原始输入，无存档。比较帧数、落点、生命、拾币、关键事件与整段状态哈希。不同平台的浮点物理可能不逐字节一致，先用 `--report` 查差异，不能自动覆盖参考。

指定条目可运行 `python3 tools/m10/replay.py first-main second-bypass joint-brake joint-overtake`。三个目录各有 routes.json 指向常规演示，probes.json 是对照。输入段依次为持续帧、按键、可选瞄准向量。R 和 L 水平移动，J 跳跃，F 开枪。相应输入在每段起点触发，坐标向下为正。甲比较花面开合与实际承重，乙比较飞行状态、登背与拾取，联试检查亮露传递和大铃位置。对照材料也有少数录屏。

视频采集独立于无头回放。可另复制 production 至空的临时工作目录，只将 lab 下四个子目录拷入该副本。用 Godot 的 --headless --import 导入一次，随后用有显示的桌面运行以下命令，三个路径均用绝对路径，预先创建空的 frames 目录。

```sh
godot --path "$game" --fixed-fps 60 --audio-driver Dummy --resolution 800x450 \
  --disable-vsync --script res://study/boot.gd -- left "$game/joint/brake.json" \
  "$temp/result.json" "room=$game/joint/room.json" capture "frames=$temp/frames" step=2
ffmpeg -framerate 30 -i "$temp/frames/%05d.jpg" -c:v libx264 -crf 16 \
  -pix_fmt yuv420p -movflags faststart "$temp/example.mp4"
```

拍片由真实玩家输入回放驱动，固定镜头。没有音轨。输入、状态和媒体索引允许核实来源。演示中的拾币仅验证接近、拾取响应和位置，没有正式经济、奖励持久化、跨房恢复或区域存档。正式实装需再核能力组合、关卡边界、表现和新玩家首遇。

## 两次首遇

默认保留初版。复现首次辨识返工，先按上述方法复制到临时 game，在仓库根目录执行 `patch -d "$game" -p1 < tools/m10/presentation.patch`。补丁按该版源码生成，只适用于该副本。分别使用 first/main.json、second/main.json 和各自 room.json 重放。两片与原片的输入和完整逐帧状态哈希相同。clips.json 用 replay 标出对应项。联合片保持返工前外观。

拍片时 joint/extra.gd 的 SHA-256 为 6a516d8002d713fa70a80858b7a138d5f7d21326acb0bde905303b3d300c74e3。归档后为 1aeab0ec55891657882ae1c79646d659583c9fc8c5fd65fe33a796322a974f49。仅为非铃碰撞体的元数据查询补入默认值，送审片对应的轨迹均已比对。
