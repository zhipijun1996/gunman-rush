# P10 同一控制器按键复放

Godot 4.7.2，从仓库根运行。统一试玩入口沿用原生会话和控制器。回放输入取代键鼠，每秒 60 步。每段独立开内存局，第一段和第四段分别从邻房的门台开始。不会创建或覆盖战役存档。

```sh
keys="$PWD/tools/room_play/p10"
out="$(mktemp -d)"
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P11 d012 "$keys/first.keys" "$out/first.json" world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P10 d012 "$keys/ascent.keys" "$out/ascent.json" world H
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P10 d012 "$keys/quick.keys" "$out/quick.json" world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P06 d014 "$keys/back.keys" "$out/back.json" world
printf '%s\n' "$out"
```

| 回放 | 核验 |
| --- | --- |
| first | 从 P11 西口入场，东板压低，跳到中墩再换西板，西岸主动领装备容量 +1。沿草阶下到横廊，穿两层薄岸抵达 P06 |
| ascent | 只额外开启钩索。挂跳换扣，斜反冲登肩，等摆锤后射击横渡，五扣到 d595。原输入在第 1133 帧触发转场，记录在转场中结束 |
| quick | 从东板下穿，在腰台等待下锤摆开，向右落下进入 P06，未领取奖励 |
| back | 从 P06 的 d014 肩台起跳，经薄岸、短挑台、配重板返回 P11。未从 P06 地面起步，主路上攀到肩台仍需壁攀 |

要核对 d595 的落脚和返回，运行 [P10 专项](../../../production/tests/room_play_p10.gd)。它在原输入结束后继续等待，到 P22 东台落稳才下穿返回。也可用 `P22 d595 H` 从上层独立体验。[P22 专项](../../../production/tests/room_play_p22.gd)覆盖备战、撤退和胜后领取。

将 `--headless` 去掉，末尾加 `capture frames=已创建的绝对目录 step=2` 即可采集跟随镜头。每两次物理步采一幅，按 30 fps 编码。无脚本试玩可用 `godot --path production --script res://game/room_play/run.gd -- P10 d012`，回访追加 `H`。

每行是持续步数、按键和可选的方向向量。`L R` 移动，`J` 跳，`F` 开火，`E` 互动，`D` 下穿，`H` 按向量出钩。空串松开按键。命令行能力选项与回放按键分开解释。P10 样本记录 `d`（右板下沉量，范围 0 到 190）、`claimed`、锤头位置、挂接目标和门口状态。跟随镜头的采样值与无渲染时可有差别。

## 下摆锤在画外时

用同一入口 `P11 d012` 和空能力启动，把 `first.keys` 换成下列文件之一，输出各存一份。用 [sunrise](../sunrise/README.md) 在原速录制时保留物理步序号，以下时刻从零开始。

| 文件 | 观察处 |
| --- | --- |
| `runoff.keys` | 右盘刚降到底就向右走。第 389 步离板，406 步碰锤。看离板前能否察觉下方的风险。 |
| `timed.keys` | 同一路线到右盘，373 步下穿，383 步落到腰台，472 步择时走，514 步满血到达薄岸。 |

这对输入用来复看预警和观察点。通过两条回放不代表每个时机都能从右盘直接冲落。
