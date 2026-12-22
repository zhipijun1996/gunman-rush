# 风铃平原开场 · M12.1–M12.5 迁移记录

[本轮授权与灰盒原件](scope.md) · [手机对照](https://plains-transfer-m125.zhipijun1996.chatgpt.site/)（仅所有者可见） · [房源与操作](../../../../production/rooms/play/README.md) · [派工与用量](routing.md) · [同版采集与核验](../../../../tools/room_play/CAPTURE.md)

**P01、P02、P03 灰盒已获认可。三房迁移和连续体验待用户审核。** 保留默认 V45 战役、原世界房源和存档。新入口在正式工程中独立运行。未制作 P04 或正式美术。

## M12.1 · 继承依据

以 `opening.zip` 的 P01 方案 04、P02、P03 为底，叠加 `p02-west.zip` 的西下弱提示。旅程入口核两包指纹，回放工具另验包内清单。制前系统独审仅做静态追查，允许使用独立入口，要求共用装配、真实越界、状态交接和接入后换人复核。

## M12.2 · 一份房源，三种用途

[可玩房源](../../../../production/rooms/play/README.md)各一份 JSON。手操、按键回放、换景共用 [会话](../../../../production/game/room_play/session.gd)，复用玩家、伤害判定和离场清理。背景地表可换成几何视图，碰撞、敌人和机关仍取本房数据。仓库根目录使用 Godot 4.7.2，新检出先运行第一条。

```sh
godot --headless --path production --import
godot --path production --script res://game/room_play/run.gd
godot --path production --script res://game/room_play/run.gd -- P02 left view=geometry
```

从 P01 醒来，A/D 移动、空格跳、下加跳穿板、W 或 ↑ 互动，按住鼠标左键瞄准、松开发射，F5 按本房入场状态重试。d001、d002 双向相连，其余外门止于试玩边界。d223 只模拟森林侧开闩，未接 F08。

过门传血量、弹药、体力和壁攀资格，不交接 `combat_energy`。发现、5 币和齿轮按房记至本次运行结束。复入重建敌人和尝试级机关。未接战役存档、正式掉落、奖励到账及写失败恢复。

## M12.3 · 机关和敌人复用

| 继承点 | 复用或扩展位置 | 复核重点 |
| --- | --- | --- |
| P01 近身拾枪、首枪开幕 | [机关装配](../../../../production/game/room_play/library/devices.gd)复用正式定义和校验。14 种通用机关见 `SUPPORTED`。另有 `shot_shutter` 绑定射击破坏。 | 远处、打偏、折返与按入口开闭 |
| P02 受击打断的哨鸟 | [敌人登记](../../../../production/game/room_play/library/encounters.gd)按 `uid` 装配。`interruptible` 读巡逻区，`bell` 处理鸟的表现，水岸视图保留幼鸟和叶丛。 | 预警与锁向、受击打断、西下 d009 撤退重遮、右下 d330 独立 |
| P03 上下两只俯冲鸟 | 同一 `fixed_dive` 行为分配两个实例，各设落点和触发范围。 | 改变起跳时机、去敌对照、撤回、壁攀回访 |

先看已登记的普通种、机关或变体是否合适。摆位和调参只改实例，换皮保留行为与实例 ID。新行为在组件库登记、校验并补旧版和新反例，默认敌人继续走原注册表。首创不预发库清单。

## M12.4 · 回放和独审

```sh
python3 tools/room_play/replay.py
out=$(mktemp -d)
echo "$out"
python3 tools/room_play/replay.py --server --confirm all --out "$out"
godot --headless --path production --fixed-fps 60 --script res://tests/room_play_host.gd
godot --headless --path production --fixed-fps 60 --script res://tests/room_play_library.gd
python3 -m unittest discover -s tests -p 'test_room_play*.py'
```

77 条包含 76 条分房输入和 1 条连续输入。`chain` 在同一进程连续跑 2,488 个物理帧，P01 经两道门到 P03 的 d003 边界。无参数只核原件。批跑保留原始差异，只有玩家坐标偏差不超过 0.01 像素且另起进程逐帧完全一致，才记为复核通过。其余差异须单列。技术回放无法证明真人手感、视听质量或首遇可读性。

接入独审首轮记录宿主 17 项和组件 107 项检查通过，同时退回铃鸟外观复用。当时只有水岸场景绘制最后一只成鸟，换房、同屏多只或改时长可能隐身或读招错位。回修改为逐实例 [挂接](../../../../production/game/room_play/library/bell.gd)，水岸与成鸟共用 [绘制代码](../../../../production/game/room_play/library/bell_art.gd)。首轮数值只对应退回前的版本。

## M12.5 · 增量交接

[按改动和角色派工](routing.md)。调度按实际消费者发本职资料和复测命令，缺证扩测。共享入口改动覆盖全部三房。原始日志按需查阅。独立审核和用户决定分开记录。

## 回修与复核

- **铃鸟复用。** 复核人检查了原 P02、P02 和 P03 各放两只、两组锁向与预警时长和单只受击打断的代码与测试记录，解除技术退回。混编或多哨兵时 `extra_trace` 不逐只报告，须核实例。
- **P01 拾枪提示。** 瞄准后跳跃曾误触松键提示。共用 `input_router.gd` 已回撤。[局部组件](../../../../production/game/room_play/library/sidearm_pickup.gd)在提示显示期间先于控制器读取 `InputRouter._queue`。检测到 `shoot_release` 才增强提示，输入仍由控制器消费。内部字段或处理顺序变动可能导致漏报，须复测跳跃、落地返回和空手松键。
- **P02 进房首帧。** 中间片第 517 帧（约 17.23 秒）漏绘桥下图示和桥上草叶。[水岸视图](../../../../production/game/room_play/views/waterside.gd)改用房界绘制首帧，之后按镜头裁剪。回修后两处均已显示，正向脚本的 1,244 张原始帧与中间版仅此帧不同。

## 当版验收结果

**宿主 17/17，组件 162/162。** 重放 77 条共 46,373 帧。批跑 76 条逐帧一致。与中间版相同，P02 的 `drill` 从第 863 帧（从零计）起有 87 帧玩家横坐标不同，最大偏差约 0.00073242 像素。另起进程重放 950 帧全部一致，无未解决差异。原失败和复跑分别见输出目录的 `report.json`、`confirm/report.json` 和 `verdict.json`。

**换景、回放、录制的连续轨迹逐字节一致**（SHA-256 前 12 位 `d49918caccdf`）。第 1,034、1,684 个物理帧分别进入 P02、P03，从 0 计。全程 5 血，无死亡或重试。

**三片技术核验通过。** 各 1,244 帧、30 fps、41.47 秒。对照上方为原版加西下修订，三段分房接续。下方为正式工程单进程过门，按键和平滑机位相同。SHA-256 前 12 位如下。

| 旧版 before.mp4 | 迁移版 after.mp4 | 对照 compare.mp4 |
| --- | --- | --- |
| `f6f060d128df` | `698ee6962f84` | `4f25a69ff276` |

独审逐帧比对文件并抽查原图。原版与迁移版仍有首枪光圈、进房姿势等细微差异，所查正向路线未见功能阻断。无音轨，未验手机真机、手操镜头或真人原速连续游玩，不能代签体验。

内容通道检查通过。原战役 P01 开场 56 项、P07 关卡和弹丸库 103 项通过，三项对应回修前的共用代码版本。普通房间整套检查尚未完成。
