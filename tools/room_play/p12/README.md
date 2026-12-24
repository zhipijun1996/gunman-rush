# P12 塔外实走

仓库根目录，Godot 4.7.2，首次检出先导入 production 项目。以下逐条从空档开始，使用真实控制器、物理和宿主，时间从第 0 步计，每秒 60 步。高路回访从塔门侧起，首访从镇口起。回放只测试此次按键覆盖的动作。

```bash
godot --headless --path production --fixed-fps 60 --script res://tests/room_play_p12.gd
out=$(mktemp -d)
for sample in first west return high descend fault; do
  case "$sample" in
    first|west) entry=bottom; abilities=() ;;
    return) entry=left; abilities=() ;;
    *) entry=right; abilities=(W D) ;;
  esac
  godot --headless --path production --fixed-fps 60 --script res://game/room_play/run.gd -- \
    P12 "$entry" "$PWD/tools/room_play/p12/$sample.keys" "$out/$sample.json" "${abilities[@]}" || exit 1
done
python3 tools/room_play/p12/check.py "$out"
```

| 输入 | 能复核的部分 |
| --- | --- |
| first | 镇口到断桥，经过柱下，主动进入 d246，再从 Z01 返回塔底。 |
| west、return | 镇口去西口和西口回镇。只验本侧开口，P08 和 P11 尚未接入。 |
| high | 贴柱、离齿、从方座下穿摆锤、蹬长坠、横穿到短坠。两次向左射击后落上短檐，双跳加反冲到承盘。第 579 步主动取物。 |
| descend | 接续 high，领完下穿，退回草台，沿途拾取铃哨掉落。 |
| fault | 和 high 前 260 步相同，提早起跳，第 273 步撞锤减一心，第 286 步重新抓住长坠。 |

领取用正式来源 `wr_P12_revisit_D`，查看 `reward` 和 `equipment99`。预警检查 `volley_cues`，只在射线能进入屏幕且发射者在画外时提示。回放中 `formal` 表示默认正式美术，`geometry` 为审核通过的塔外动态灰盒。二者共用同一角色、房源和镜头。

## 切景复测

在仓库根目录运行 `python3 tools/room_play/p12/parity.py "$(mktemp -d)"`，一次启动完成九条路线，并在首访与登高下撤时按固定步数切换 F6。逐步比对除了视图标签以外的所有运行字段。有原灰盒证据目录时可加 `--approved build/p12-job/v2`，另外核对改造前的记录。此检查不覆盖画面，需要实录另验。

## 塔门侧对照

在上面的同一输出目录中另跑三种来向。仅 W 可以爬到短檐，仅 D 在本组输入中抓不住钟柱，无能力可从塔门回西口。只证明这些走法。下面的检查还对照全能力回访的画外扇射提示与实得装备。

```bash
for sample in tower-wall tower-double tower-west; do
  case "$sample" in
    tower-wall) abilities=(W) ;;
    tower-double) abilities=(D) ;;
    tower-west) abilities=() ;;
  esac
  godot --headless --path production --fixed-fps 60 --script res://game/room_play/run.gd -- \
    P12 right "$PWD/tools/room_play/p12/variants/$sample.keys" "$out/$sample.json" "${abilities[@]}" || exit 1
done
python3 tools/room_play/p12/variants/verify.py "$out"
```

## 同版取景

需有 X11 显示、Python Pillow、ffmpeg 与 ffprobe。新建输出和临时目录，先对实装、房源及输入写摘要。依次录制，每段使用独立进度，录制期间不要修改任何受核文件。每两步抓一帧，输出 30 fps 原速无声完整片。全景调用宿主后另置定点相机，隐藏 HUD，不能代表玩家实际视野。

```bash
export B="$(mktemp -d)"
film="$(mktemp -d)"
find production/game/room_play tools/room_play/p12 -type f \( -name '*.gd' -o -name '*.keys' \) -print0 | \
  sort -z | xargs -0 sha256sum > "$film/source.sha256"
sha256sum production/rooms/play/P12.json production/rooms/world/receivers/Z01.json >> "$film/source.sha256"
for route in first panorama descend fault; do
  python3 tools/room_play/p12/capture.py "$film" "$route" || exit 1
done
(cd "$film" && sha256sum -c *.capture.sha256)
```
