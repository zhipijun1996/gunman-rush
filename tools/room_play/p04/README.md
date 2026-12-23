# P04 v2 地刺登高与哨兵回放

从仓库根目录用 Godot 4.7.2 复现。新检出先运行 `godot --headless --path production --import`。以下为 Bash，输入文件是[统一试玩](../../../production/rooms/play/README.md)使用的 JSON 按键段。每次启动只使用独立内存进度，普通枪、单跳、无壁攀。固定 60 Hz，`t` 从 0 开始。核对本轮房源和两项专项，再按需逐条回放。

```bash
echo '9701364c7501d1189c22db69bb16c01d0e11400b48d99c2b306eb983861fe06d  production/rooms/play/P04.json' | sha256sum -c -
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
for sample in gear press fire edgefire cskip; do replay_p04 "$sample" P04 right; done
replay_p04 hit P04 right
replay_p04 reverse P04 left
replay_p04 d003 P03 d003
replay_p04 d004 P05 d004
for sample in normal late stop rim; do replay_p04 "$sample" P04 right; done
echo "$out"
```

每条轨迹独立写入同名 JSON。按 `room`、`hp`、`floor`、`crossing`、`revision`、`gear`、`enemies` 和 `events` 核对。位置为身体中心。需要画面时去掉 `--headless`，在 `world` 后追加 `capture`。实际操作用 `godot --path production --script res://game/room_play/run.gd -- P04 right`。不指定存档槽，可避开不兼容的旧 P04 进度。

上路从右翼起跳，按站稳顺序把五处踏面记作 A 至 E，脚面高度 y 分别为 728、526、410、258、172。C 是中刺左边的哨兵射击区，E 是齿轮台。以下 `fire.keys` 对应 v2 录像的完整反击路线，和证据包中的 `probes/clean.keys` 相同。

| 输入 | 核对点 |
| --- | --- |
| main | 下路向左，第二缝起跳后向右射。t725 进入 P05，5 心，未领齿轮。 |
| reverse | 从左门上层向右，经长洲下穿走廊，t746 进入 P03，5 心。 |
| hit | 第一道刺扣 1 心，回右口后恢复控制。 |
| gear | C 上等哨兵 t516 发射，t540 跳开，t584 落 D。哨兵仍存活，t667 主动领 TG01，t846 落西岸，5 心。 |
| press | C 上多等 43 帧，t558 中弹扣 1 心，向右退约 40 像素，t627 仍能落 D。 |
| fire | C 上多向左走 5 帧，t450 向左下射，t459 击杀。和 press 同在 t583 起跳，t627 落 D，t710 领取，t889 落西岸，5 心。 |
| edgefire | C 上未给反冲留足空间，t454 撞中刺，回右口。 |
| cskip | C 左缘起跳，t451 朝右下 (1, 0.92) 射，t474 直接站上 E 右沿。样本止于落台，未领齿轮。 |
| side | 从中部下穿，t540 到第一档未揭示，t570 发现，t725 越线，t728 退到井内左台 (886,1247)，未领齿轮。 |
| up | 独立从井内左台起跑，四次跳起向下射，t232 回到长洲。P17 尚未接入。 |
| d003、d004 | 分别从 P03 和 P05 经真实门线进入 P04，再回出发房。两次切房分别在 t30 和 t129。 |
| normal、late、rim | 第二缝不射击，分别在 t159、t168、t165 触刺。只验证这些起跳时点。 |
| stop | 两次停步，第二跳补一发平射，t231 落稳，5 心。 |

[房内专项](../../../production/tests/room_play_p04.gd)核对扣血、重试、领取、发现和存储拒绝。[接缝专项](../../../production/tests/room_play_p04_seams.gd)核对往返、偏轴、擦顶、回退和重试。单点用例含起点定位，整段回放只给按键。帧号是本版输入的观察值，修改平台或动作后需要重新核对。
