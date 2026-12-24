# P11 灰盒按键复放

使用 Godot 4.7.2，在仓库根目录逐段执行。每段单独开局，只带普通枪，使用一次性的内存存档。脚本每秒向控制器送入 60 步按键。输出文件含每步位置、血量、金币和镜头，`detail_trace` 记录翼兽状态。

| 按键 | 起点 | 路线 |
| --- | --- | --- |
| `ride.keys` | P12 d013 | 向左过门，平射、乘背、跃取 5 币，停在 P11 的 d012 门内 |
| `back.keys` | P11 d012 | 向右跃上托叶避冲，借反冲跨叶，步行穿过 d013 进入 P12 |
| `hit.keys` | P11 d013 | 向左走到东岸停下，记录冲锋造成的伤害 |

```bash
keys="$PWD/tools/room_play/p11"
out="$(mktemp -d)"
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P12 d013 "$keys/ride.keys" "$out/ride.json" world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P11 d012 "$keys/back.keys" "$out/back.json" world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P11 d013 "$keys/hit.keys" "$out/hit.json" world
printf '%s\n' "$out"
```

在桌面看跟随镜头时，将 `--headless` 换为 `--resolution 960x540`，并在命令末尾追加 `capture`。固定步长复放的渲染速度随设备变化。d012 只验 P11 门内，P10 待接。按键中的 `L`、`R`、`J` 表示左、右、跳，`F` 在该段首步按给定方向开枪。
