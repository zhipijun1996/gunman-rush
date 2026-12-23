# P04 v3 地刺登高、高空横穿与飞羽铃哨

从仓库根目录用 Godot 4.7.2 复现。新检出先运行 `godot --headless --path production --import`。以下为 Bash，输入文件是[统一试玩](../../../production/rooms/play/README.md)使用的 JSON 按键段。每次启动只使用独立内存进度，普通枪、单跳、无壁攀。固定 60 Hz，`t` 从 0 开始。核对本轮房源和两项专项，再按需逐条回放。

```bash
echo '63180757e806b0b24d8867ac73ee8c54916d1a2af89287f671684e9d2508ac13  production/rooms/play/P04.json' | sha256sum -c -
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
for sample in gear press fire miss fastjump delay lowerdrop eastshort leftlimit rightlimit leftgear; do
    replay_p04 "$sample" P04 right
done
for sample in directup offedge maxedge westclimb; do replay_p04 "$sample" P04 left; done
replay_p04 reverse P04 left
replay_p04 d003 P03 d003
replay_p04 d004 P05 d004
for sample in normal late stop rim; do replay_p04 "$sample" P04 right; done
echo "$out"
```

每条轨迹独立写入同名 JSON。按 `room`、`hp`、`floor`、`crossing`、`revision`、`gear`、`enemies` 和 `events` 核对。位置为身体中心。需要画面时去掉 `--headless`，在 `world` 后追加 `capture`。实际操作用 `godot --path production --script res://game/room_play/run.gd -- P04 right`。不指定存档槽，可避开不兼容的旧 P04 进度。

录屏 `gear` 和 `main` 从 t0 开始，`press` 与 `fire` 从 t450 开始，日志均从 t0 开始。录像为无声 30 fps，表中 t 是 60 Hz 物理步。飞羽铃哨 `wing` 在 (1390,156)。t453 有画外预警，t460 被高刺座遮断。t521 的有效预警同屏，t560 发出三枚扇形弹。

| 输入 | 核对点 |
| --- | --- |
| gear | 从东桥翼折返登高。t531 起跳，6 帧后右射，低穿敌人。t593 再向右射，向左越刺，t598 敌人 9→4 血。t671 抵拱顶，t722 落低台，t850 取 TG01，t1007 回门栅，t1068 落地，5 心。 |
| press、fire | 停步会在 t632 中弹。若 t530、548 两枪反击，t564 击杀，t633、634、683 钱包依次为 5、10、20 金。 |
| miss、fastjump | 回身枪打空，t630 仍可落稳。第一跳多按 8 帧再横冲，t550 先撞飞敌。 |
| delay | 同样短跳但晚 50 帧。t592 中弹，t608 触刺，连续扣两心，t643 已回右门。 |
| lowerdrop | 高处越过低接台，t749 落到宽地面，5 心。 |
| leftlimit、rightlimit、leftgear | 在 x121.27、183.10 站稳都可领齿轮。x116.94 超出范围。三条均从右口起。 |
| westclimb、eastshort | 左入经西桥翼 t419 登桥心。右入从东脚竖冲可略去一折，t333 到第二层东台。 |
| directup、offedge、maxedge | 从左门栅向上直冲，脚底差约 16 像素。两次离沿后斜冲都未踩到低台，未穷举角度。 |
| main | 下路向左，第二缝起跳后向右射。t725 进入 P05，5 心，未领齿轮。 |
| reverse | 从左门上层向右，经长洲下穿走廊，t746 进入 P03，5 心。 |
| side | 从中部下穿，t540 到第一档未揭示，t570 发现，t725 越线，t728 退到井内左台 (886,1247)，未领齿轮。 |
| up | 独立从井内左台起跑，四次跳起向下射，t232 回到长洲。P17 尚未接入。 |
| d003、d004 | 分别从 P03 和 P05 经真实门线进入 P04，再回出发房。两次切房分别在 t30 和 t129。 |
| normal、late、rim | 第二缝不射击，分别在 t159、t168、t165 触刺。只验证这些起跳时点。 |
| stop | 两次停步，第二跳补一发平射，t231 落稳，5 心。 |

[房内专项](../../../production/tests/room_play_p04.gd)核对扣血、重试、领取、发现和存储拒绝。[接缝专项](../../../production/tests/room_play_p04_seams.gd)核对往返、偏轴、擦顶、回退和重试。单点用例含起点定位，整段回放只给按键。帧号是本版输入的观察值，修改平台或动作后需要重新核对。
