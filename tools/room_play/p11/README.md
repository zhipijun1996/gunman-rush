# P11 下沉蚱蜢巢按键复放

默认显示《晨潮》布景和蚱蜢。手操时按 F6 切回旧灰盒，再按一次恢复。复放时在命令末尾加 `view=geometry` 可直接看灰盒，加 `toggle=300,450,780,910` 可在 `nest.keys` 经过两岸时临时切回旧画面。挡枪与击倒见[交战复放](counter.md)。

用 Godot 4.7.2 在仓库根目录运行。每段以普通枪、满血、零币起步，使用独立的内存存档。控制器每秒接收 60 步按键。输出记录玩家、镜头、各只蚱蜢和金币状态。

| 按键 | 起点 | 路线 |
| --- | --- | --- |
| `nest.keys` | P12 d013 | 向左过门，从东叶引虫换层，下探取 5 币。向下开枪增高，落在厚台双虫中间，短跳诱虫、低跳跨刺，从西叶出巢，无伤停在 P11 的 d012 门内 |
| `back.keys` | P11 d012 | 从西叶跳到厚台左沿，短跳诱虫后从下方穿过。向后开枪越过东槽和守阶虫，无伤、零币经 d013 进入 P12 |
| `hit.keys` | P11 d013 | 从东岸直落币龛边，走近蚱蜢受伤 |

```bash
keys="$PWD/tools/room_play/p11"
out="$(mktemp -d)"
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P12 d013 "$keys/nest.keys" "$out/nest.json" world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P11 d012 "$keys/back.keys" "$out/back.json" world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P11 d013 "$keys/hit.keys" "$out/hit.json" world
printf '%s\n' "$out"
```

看实机跟随镜头时，把 `--headless` 换成 `--resolution 960x540`，并在命令末尾追加 `capture`。固定步长复放时，实际渲染速度随设备变化。这组历史按键仅验 P11 门内。d012 双向实走见 [P10](../p10/README.md)。

按键数组的首项为持续步数。`L`、`R`、`J` 分别为左、右、跳，`F` 在该段首步开枪，后两项指定方向，省略方向时朝下开枪。空字符串表示松开按键。

`v1/` 留存旧版输入与复放说明，适用于改造前的 P11。
