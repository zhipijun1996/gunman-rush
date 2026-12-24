# 奖励房实机复现

使用 Godot 4.7.2，在仓库根目录执行。先按[统一入口](../../../production/rooms/play/README.md)导入资源。录屏使用 X11、Mesa OpenGL 3、Python 3.11+、Pillow、ffmpeg 和 ffprobe。无显示器时可在 Xvfb 下运行。以下从邻房接近井口的出生点开始，沿正常输入跨边界，下井后再回到来处。实录不剪辑，不含音轨。单独的全景用整房相机隐藏界面。

| 目标 | 起点 | 井口 | 输入 |
| --- | --- | --- | --- |
| P16 | P02 | d009 | [脚本](p16.keys) |
| P20 | P19 | d331 | [脚本](p20.keys) |
| P17 | P04 | d010 | [脚本](p17.keys) |

P16 沿用已通过的回放。P20 下探登篮，取 TG03，再回到右岸。P17 先反冲越过断岸取装备，再从半台入谷，两次越过冲锋怪，拾完小箱的七枚金币。只经过、不击倒，所以这条回放没有怪物掉落。复核两路时，分别检查空手离开、单独领取和回来补拿。按实际选择核对从入房到第一次取奖的过程，别把回程动作算到去程。

将参数设成表中对应行。每次输出到新目录，保留路径下的按键和实测记录。

```bash
set -eu
export LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=3
export GODOT_SILENCE_ROOT_WARNING=1
here=tools/room_play/treasures
work=$(mktemp -d)
echo "$work"
room=P16
neighbor=P02
edge=d009
route="$here/p16.keys"
python3 "$here/capture.py" "$work/sync" "$route" --room "$neighbor" --edge "$edge" --headless
python3 "$here/capture.py" "$work/first" "$route" --room "$neighbor" --edge "$edge" --compare "$work/sync/trace.json"
python3 "$here/capture.py" "$work/map" panorama --room "$room" --edge "$edge"
```

查看 `first/run.mp4`、`map/pan.png` 和 `first/trace.json`。输入以 60 Hz 物理刻度记录，视频每两刻取一帧，导出 1280×720、30 fps。轨迹中的 `formal` 表示宿主默认显示模式，本次三房在该模式下显示《晨潮》正式美术。先前录制的同名模式是当时的彩色灰盒，比较时请核对源文件版本及逐刻度状态。脚本使用新建的独立试玩状态，覆盖对应井口的局部路线。另用 `production/tests/room_play_p16.gd`、`production/tests/room_play_p20.gd`、`production/tests/room_play_p17.gd` 分项验证领奖、过门、拒写与重载，不能据此推断在手机上的操作手感。


### 核对正式视图

在试玩中用 F6 切换。开局直接看原灰盒时在房间入口参数后加 `view=geometry`。下列检查包括三房来回入口、视图可见性和已获批准的运行组件。录屏和整房图仅用于审阅，不替代手操。

```bash
python3 tools/room_play/catalog.py --smoke P16 P17 P20
godot --headless --fixed-fps 60 --path production --script res://tests/room_play_treasure_views.gd
```
