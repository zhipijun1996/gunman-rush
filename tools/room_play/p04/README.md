# P04 双孔桥、固定轴刺轮与飞羽铃哨

从仓库根目录用 Godot 4.7.2 复现。新检出先运行 `godot --headless --path production --import`。以下为 Bash，输入文件是[统一试玩](../../../production/rooms/play/README.md)使用的 JSON 按键段。每次启动只使用独立内存进度，普通枪、单跳、无壁攀。固定 60 Hz，`t` 从 0 开始。核对本轮房源和两项专项，再按需逐条回放。

```bash
echo 'c683868224ac7d85440036cb9472ed3db7e21f065808795aa9b6a4442b50fb83  production/rooms/play/P04.json' | sha256sum -c -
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
for sample in gear press fire fire2 top graze highwheel miss fastjump delay lowerdrop eastshort leftlimit rightlimit leftgear; do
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

## 双孔桥版实测

以下按键只用普通枪、单跳。t 为从 0 开始的物理步，录像每两步采一帧。侧门测试与过门后继续操作分开检查。实录跨房长片另从邻房开始，勿混用时码。

| 样本 | 实走结果 |
| --- | --- |
| gear | t272、332、399、462 登高。t453 的预警在 t461 中断，t522 再次预警。t531 短跳、t537 向右射，t557 从哨下穿过。t850 主动领 TG01，t1007 回门栅，t1068 落地，5 心。 |
| fire2 | t530、548 两枪，t564 击败哨兵，t609 借反冲越刺。t647、648、665 钱包变为 5、10、20 金，t726 仍有 5 心。 |
| fire、press、delay | v3 的 fire 现为失手样本，t649 触刺，t669 送回入口。press 站定到 t634 中弹。delay 在本版可无伤落稳。 |
| graze | t297 擦到轮后扣 1 心，t306 仍可落上桥心。 |
| top、highwheel | 二层东台左端延至 x2040。高台落下 t514 擦轮、t527 站回东台，短跳失误 t432 擦轮、t441 站稳，均剩 4 心。继续向左走出板端仍可能受伤。 |
| eastshort、westclimb | 从右岸借向下射击直上二层东台，或从左侧到桥心，均可满血。 |
| lowerdrop | 错过低接台可落回下路，t749 无伤落稳。 |

main 与 reverse 走下路。side 可进 P17，up 是从 P04 井内入口起步的独立样本。d003、d004 从邻房开始原路往返。其余历史输入保留用于探索边界，旧版观察值见[历史记录](../../../docs/project/worklines/plains_p04/scope.md)。

[房内专项](../../../production/tests/room_play_p04.gd)另核旋转机关、可穿拱洞、刺面、四币与重载。[接缝专项](../../../production/tests/room_play_p04_seams.gd)核偏轴、擦顶、回退和交还控制。定位试验与连续按键分开统计。
