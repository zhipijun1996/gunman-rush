# 工城回平原与蕈灯地穴口

使用 [统一试玩](../../../production/rooms/play/README.md) 的 Godot 4.7.2 控制器、碰撞和跟随相机。每条输入从独立内存局开始。以 60 Hz 按物理步执行，录屏每两步采样一次。只有从工城回访的测试初态设 W（爬墙），不授予钩索或其他移动技能。起点和终点均在平原内。

在仓库根目录运行，输出路径应为空。

```sh
mkdir -p build/return-runs
run_plains_return() {
  local take=$1 room=$2 entry=$3
  shift 3
  godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- \
    "$room" "$entry" "$PWD/tools/room_play/returning/$take.keys" \
    "$PWD/build/return-runs/$take.json" world capture "$@"
}
run_plains_return p15 P14 d221 W
run_plains_return west P13 d018 W
run_plains_return up P15 d225
run_plains_return climb13 P13 d019
```

| 输入 | 步数 | 检查点 |
| --- | ---: | --- |
| p15 | 2585 | 从 P14 经 P13 到 P15。草筐、伞背、伞下回望和西伞。结束时满血、17 币，d225 仅见本侧 |
| west | 1144 | P13 → P03 → P13 → P14。d017 双向，d018 向东 |
| up | 1238 | P15 → P13 → P03。无 W 反冲上行，经 d019 回到井底侧台 |
| climb13 | 520 | 从 P13 下口独立起步，无 W 到村岸，不取币 |

输入中每行给出持续步数、按键串和可选瞄准向量。L、R 移动，J 跳，F 开枪。不可用直入相邻房间代替过门录像。回放西岸途中未涉及 P15，接通 d019 后重新实跑的日志与接通前完全一致。

`p14.keys` 与 `p13.keys` 是逐房送审时的历史短跑。分别以 P14 d221 W 起跑，源代码和轨迹见[分版记录](../../../docs/project/worklines/plains_return/scope.md)。原版终点当时是未接的 d018 或 d019，后续已成为真实过门。最终连跑使用 `p15.keys`。
