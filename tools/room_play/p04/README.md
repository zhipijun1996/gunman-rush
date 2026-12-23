# P04 v4 桥翼登高、跨槽与末翼取物

从仓库根目录用 Godot 4.7.2 复现。新检出先运行 `godot --headless --path production --import`。以下为 Bash，输入文件是[统一试玩](../../../production/rooms/play/README.md)使用的 JSON 按键段。每次启动只使用独立内存进度，普通枪、单跳、无壁攀。固定 60 Hz，`t` 从 0 开始。核对本轮房源和两项专项，再按需逐条回放。

```bash
echo 'a695ac4fd8390d2bdfdab85cc313a70599e92a70ee41fb531991727123e6ae52  production/rooms/play/P04.json' | sha256sum -c -
godot --headless --fixed-fps 60 --path production --script res://tests/room_play_p04.gd
godot --headless --fixed-fps 60 --path production --script res://tests/room_play_p04_seams.gd

out=$(mktemp -d)
replay_p04() {
    godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- \
        "$2" "$3" "$PWD/tools/room_play/p04/$1.keys" "$out/$1.json" world
}
replay_p04 main P04 right
replay_p04 side P04 right
replay_p04 up P04 bottom
for sample in gear press fire early inset near riselate wait lowshot slip edge bare bare2 safe shortcut nearshort; do
    replay_p04 "$sample" P04 right
done
for sample in left left2; do replay_p04 "$sample" P04 left; done
replay_p04 reverse P04 left
replay_p04 d003 P03 d003
replay_p04 d004 P05 d004
for sample in normal late stop rim; do replay_p04 "$sample" P04 right; done
echo "$out"
```

每条轨迹独立写入同名 JSON。按 `room`、`hp`、`floor`、`crossing`、`revision`、`gear`、`enemies` 和 `events` 核对。位置为身体中心。需要画面时去掉 `--headless`，在 `world` 后追加 `capture`。实际操作用 `godot --path production --script res://game/room_play/run.gd -- P04 right`。不指定存档槽，可避开不兼容的旧 P04 进度。

录屏 `gear` 和 `main` 从 t0 开始，`press` 与 `fire` 从 t290 开始。录像无声，30 fps。以下 t 为日志从 0 起算的 60 Hz 物理步。为区分两条同名输入，`riselate.keys` 对应 v4 证据包的 `probes/late.keys`，`late.keys` 仍对应 `walk/late.keys`。

| 输入 | 核对点 |
| --- | --- |
| gear | 右栅起步。t277、328、371 各落到桥翼下阶、上阶与长跨右岸。t456 回身右射，t461 敌人 9→4 血，t486 落低岸。t548 上末翼、t583 站领奖阶、t613 取 TG01。向左走落，t789 回到门前，5 心。 |
| early、inset、near、riselate | 提前按跳或在 x2325、2286 停步后都能上阶。拖到 x2277 才跳，t241 触桥刺。 |
| wait、lowshot、slip | 两阶均可停步，最后上冲才预警。下阶过早平射，t288 擦齿。上阶走出左沿，t376 落西桥栅，5 心。 |
| press、edge | 分别停在 x1549、1597，t450、463 中弹，退到 x1590、1638，均扣 1 心。 |
| fire | t399、416 连射，t427 击杀，t537 收齐 20 金。t605 落低岸，5 心。 |
| bare、bare2、safe | 两次尝试满跳越过 244 像素的槽都触刺。停 30 帧再从 x1237 起跳补枪，虽未命中，t519 无伤落稳。 |
| shortcut、nearshort | 从低岸两次斜冲都落到末翼下阶，仍需再跳领奖。 |
| left、left2 | 左门高栅离沿后尝试斜冲，均未登上末翼。已移除西向起攀栅，左来可穿桥下去右栅起攀。 |
| main | 下路向左，第二缝起跳后向右射。t725 进入 P05，5 心，未领齿轮。 |
| reverse | 从左门上层向右，经长洲下穿走廊，t746 进入 P03，5 心。 |
| side | 从中部下穿，t540 到第一档未揭示，t570 发现，t725 越线，t728 退到井内左台 (886,1247)，未领齿轮。 |
| up | 独立从井内左台起跑，四次跳起向下射，t232 回到长洲。P17 尚未接入。 |
| d003、d004 | 分别从 P03 和 P05 经真实门线进入 P04，再回出发房。两次切房分别在 t30 和 t129。 |
| normal、late、rim | 第二缝不射击，分别在 t159、t168、t165 触刺。只验证这些起跳时点。 |
| stop | 两次停步，第二跳补一发平射，t231 落稳，5 心。 |

[房内专项](../../../production/tests/room_play_p04.gd)核对扣血、重试、领取、发现和存储拒绝。[接缝专项](../../../production/tests/room_play_p04_seams.gd)核对往返、偏轴、擦顶、回退和重试。单点用例含起点定位，整段回放只给按键。帧号是本版输入的观察值，修改平台或动作后需要重新核对。
