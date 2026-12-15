# Gunman Rush

Godot 4.7.2 类银河恶魔城。[V46 开发分支](docs/project/worklines/v46/foundation.md)从 `production/project.godot` 的标题进入独立存档的 V45 地图基线，地图包含 16 区、323 房与 416 条连接。玩家从 P01 起身拾枪，穿过田渠、风谷和旧路，在 P06 运粮场借秤登桥，在 P07 驿院打完两波连战后进入 P08 钟外小镇。小镇的西驿、铃铺与回乡长桌已接入正式宿主。从镇下风车院打通调律棚和钟心前庭，也可走观景屋顶、检修台或回访壁缝。风铃平原 P01–P22 均有正式房源，跨区另外保留七处接收段。[运行绑定](production/config/imported_world/bindings.json) · [逐房设计与审核](docs/project/worklines/room_rebuild/scope.md)

| 目的 | 从哪里开始 |
| --- | --- |
| 接续世界 | [地图输入及版本](docs/data/world/README.md) · [实际房间](production/rooms/world) |
| 制作新房 | [普通房间规范](docs/bible/room_authoring.md) · [机关目录](docs/data/world_objects.md) · [代码与素材](docs/project/module_map.md) |
| 接续项目 | [开发入口](AGENTS.md) · [当前状态](docs/project/current_state.md) · [旧 demo 迁移核对](docs/project/worklines/room_rebuild/runtime-inheritance.md) · [任务表](docs/project/tasks.md) |
| 复玩平原 | [启动、归档与独立恢复](docs/project/worklines/plains_bible_v2_01/scope.md) · [原有线上试玩](https://zhipijun1996.github.io/gunman-rush/) |

在仓库根目录运行：

```sh
python3 tools/setup_environment.py --engine-only
python3 tools/check_ordinary_rooms.py
bash tools/godot.sh --path production
```

最后一条运行重做版的[标题场景](production/game/application/world_shell.tscn)。选择「新游戏」从 P01 开始，「继续游戏」读取专用存档。组件组装夹具单独使用 `res://tests/assembly_room.tscn`。复玩冻结平原使用 `bash tools/godot.sh --path .`。
