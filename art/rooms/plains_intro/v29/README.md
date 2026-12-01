# v29 平原起步三房的实机画面

本页前半保留 v29 已审核画面的说明。当前工程的 v43 房间尺寸、实际动作和同版实录见[逐房施工](../../../../docs/project/worklines/room_rebuild/scope.md)与[七房审稿页](https://clock-world-v29-review.zhipijun1996.chatgpt.site/v43/)。

整房图由正式世界宿主按锁定绑定装配。采集相机覆盖房间文档的整个 `bounds`，隐藏界面，并按每世界单位一个像素单次渲染。P02 的下边界为 845.8593，最后一行也计入输出。P03 以竖图保留完整上下折返。

| 房间 | 整房 PNG | 触控录像所示路线 |
| --- | --- | --- |
| P01 风铃坡起点 | 1560 × 825 | 主线从起身拾枪开始，反冲登箱架，收取五币，从架上跳到干沟对岸并走入 P02。另一新档直接下到沟底，在东侧土坎前普通起跳，登上同一片草岸并走入 P02。 |
| P02 田埂反冲教学 | 1650 × 846 | 西岸准备、登钟台、沿东渠台阶下井进入 P19。从田渠侧沟井台跳回 P02，在石井内壁前站稳。 |
| P03 沟谷升坡 | 840 × 1395 | 搜索五币，召回绞车并站上操作，将自己送至卸货岸。击退哨兵，越入谷风，向左退出在中段歇风台落地；再次借风上行，无 W 抵达西上旧路。 |

所有录像均从生产标题的「新游戏」进入。P02、P03 在当前独立新档实际取得 P01 地枪后，由正式宿主在各自的接收门装载，视频从门内开始。每条路线分别保存连续原速画面及引擎音轨，通过分别按下、拖动、松开虚拟手指操作正式触控面板。移动与攻击都使用正常控制器、碰撞和跟随镜头。环境为桌面 Godot 的手机横屏布局。

在仓库根目录运行下列命令。录屏需要可用的图形显示、项目锁定的 Godot、FFmpeg、Python 3 和足够的临时空间。无物理显卡时可以使用 X11 软件渲染。本轮评审机使用 `LIBGL_ALWAYS_SOFTWARE=1 LP_NATIVE_VECTOR_WIDTH=128 LP_NUM_THREADS=2`，并把 `MESA_SHADER_CACHE_DIR` 指到本次录制的空目录。

```sh
for room in P01 P02 P03; do
  bash art/rooms/plains_intro/record.sh "$room" /tmp/plains-room-review || exit 1
done
```

只需重拍 P01 两条路线时，运行 `bash art/rooms/plains_intro/record.sh P01 /tmp/world-v29-p01-r3`。脚本为每条路线创建独立的临时存档。每房输出 `*-overview.png`、`*-play.mp4`、`*-cover.jpg`。随片普通镜头定帧来自同一段录制中的视口原图。P01 另输出 `P01-low.mp4` 及 `P01-low-cover.jpg`。主线 `loft_view`、`high_bank` 显示箱架上望对岸及跳落位置；下路 `ditch_floor`、`low_bank` 显示沟底和汇合处。两档都由实际移动穿过 d001，在 P02 西岸落稳。P02 的 `west_bank`、`bell`、`well_wall` 用于核对同一 TileSet 的岸缘、钟台与井壁，P03 的 `loading_bank`、`hoist`、`unloading_quay`、`updraft`、`windbreak`、`west_road` 显示低谷远山、绞车载人上升、卸货岸远望、随风离地、歇脚与西上门承重岩壁。`*-sources.json` 记录锁包、房间文档、区域 TileSet 与图集、实际地形绘制脚本和房间景片的文件指纹。整房图先核对世界包与正式文档的边界；视频在实际确认拾取、落点、奖励或通路后记录帧号，剪去镜头准备和退出段。[房间构图采集](overview.gd) · [触控动作及断言](play.gd) · [按帧导出](export.py)

## P05 森林岔路与 P06 磨坊

v38 的三个森林岔路镜头记录了原 1140 × 855 房间；v42 的四段磨坊影片记录了原 1770 × 1020 房间。这两组历史视频可从相应发布归档查看。当前普通录制入口 `bash art/rooms/plains_intro/record.sh P05 /tmp/p05-review` 和对应的 P06 命令采集 v43 实体与路线。[P05 弹板、支沟、林缘](../../P05/README.md) · [P06 踏板离合、粮秤和回访](../../P06/README.md)
