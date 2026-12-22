# 同一入口试玩与切景

在仓库根目录配合 Godot 4.7.2 使用。新检出先运行 `godot --headless --path production --import`。

```sh
python3 tools/room_play/catalog.py
godot --path production --script res://game/room_play/run.gd
godot --path production --script res://game/room_play/run.gd -- P02 left view=geometry
godot --path production --script res://game/room_play/run.gd -- P05 right
godot --path production --script res://game/room_play/run.gd -- P19 bottom
godot --path production --script res://game/room_play/run.gd -- P06 d005
godot --path production --script res://game/room_play/run.gd -- P07 d006
```

不传参从 P01 醒来。只传房号采用清单的默认入口。A/D 移动，空格跳，下加跳穿单向板，W 或 ↑ 互动，鼠标左键瞄准、松开发射。F6 在当前画面和几何检查层间往返。开局直接看几何时，在房号和入口后加 `view=geometry`。

| 来源 | 选房与连通 | 报酬、重试与边界 |
| --- | --- | --- |
| 本目录灰盒数据 | P01↔P02 用 d001，P02↔P03 用 d002，P02↔P19 用 d330。P05 独立 | F5 按本房入场状态重试。过门延续血量、弹药、能量和壁攀资格，金币、齿轮与发现按房保留至本次运行结束。敌人与尝试级机关复入时重建。d223 仅森林侧接缝，可用 `progress=临时文件` 验开闩回执 |
| 原版世界文档与正式画面 | P06↔P07 用 d006。P06 也可从 d005、d014、d224 开始，P07 另有 d007 | [试玩适配器](../../game/room_play/stage/host.gd) 复用 WorldGameHost、普通房会话、原版装配和反馈。本次进度仅在内存中，F5 重开当前入口并清空试玩进度。灰盒的 hp、ammo、W 等起步参数不适用 |

允许通行的未接外门止于试玩边界，原版拒绝通行仍走原生回退。直接从某入口开始只检查入场。P05 与 P06 的 d005 未连，P11 保留单独入口。此处独立于默认战役，无全区通路、正式存档或新美术验收含义。

## 接入已获准的实现

下列约定只描述数据、接口和检查。房间构思、体验、机制选择和画面由创作者决定。只有已选定且获准实装的内容进入技术派工。

- 灰盒只用一份 `房号.json`，文件名与 `id` 一致。[会话](../../game/room_play/session.gd) 同时供手操、录制和回放使用。坐标为房内像素，原点在左上，右、下为正。点写 `[x,y]`，矩形写 `[x,y,w,h]`。`bounds` 限定相机，`entrance` 指定身体中心，首项为默认入口。用 24×36 身体验证净空。
- `solids` 含底壳、门下收口及实体平台，`ledges` 为单向板，轮廓用 `vault` 或多段 `walls`。碰撞与绘制读同一份几何。外壳可伸出房界。改动顺序时同步核对 `timber` 中从零起算的实体索引。
- `sides` 每项为 `[门号,门线x,向外符号,登记上沿y,登记下沿y,物理地板y]`，左侧符号为 -1，右侧为 1。`wells` 每项为 `[门号,中心x,门线y,半宽,可选向外符号]`，默认向下，-1 向上。门段不生成实体。双向接通时，两房的 `links` 用同一门号分别指向 `[对房号,对房入口名]`。实走双向、回退和复入。
- 敌人与机关共用房内唯一的 `uid`，保留 `player` 与 `none`。移动、换皮时保留 UID。类型用 `id`，行为用 `variant`，外观用 `skin`。查[变体登记](../../game/room_play/library/encounters.gd)与[机关清单](../../game/room_play/library/devices.gd)。普通机关使用 `id, uid, x, y, params`，按正式定义校验属性及端口。灰盒机关只提交本次尝试的状态。
- [视图入口](../../game/room_play/views/setup.gd) 的 `install_scenery` 设置背景与地表，`install_details` 按 `view` 挂局部动效和共用相机。增设局部观察器时在 `DETAILS` 登记脚本。无观察器的基础画法由 `catalog.py` 的 `BASE_VIEWS` 识别。换景只改变显示，保留原角色、镜头、读招、交互和状态提交。
- 已有正式房沿用原版 `bindings.json` 和 `rooms/world/房号.json`，在 `stage/host.gd` 的 `ENTRIES` 登记默认门。核对 `WorldGameHost._install_plains`、对应的原版装配、`stage/geometry.gd` 的切景对象及 `stage/record.gd` 的状态读取。避免复制灰盒或创建第二套世界状态。登记表沿用双引号字典字面量。
- `catalog.py` 校验两种来源的冲突、默认门、视图、入口别名及已声明链接。新增组件时在 `brief.py` 按实际使用条件补 `components`，登记对应复测并补测试。新消费者缺少专项时，`missing_replay` 提示缺口，`--run` 停止。共享路径及无法定位消费者的源文件默认扩到全部注册房。组件迁移、删除或调用关系不确定时，对仍存在的宿主文件加 `--all` 扩测，另核对旧消费者。

## 在同一灰盒上挂独立布景

[视图入口](../../game/room_play/views/setup.gd) 的 `ART` 按房号选择布景脚本，与 JSON 的 `view` 分开。当前登记表为空，五间灰盒继续使用原有 `Scenery`。P06、P07 仍由原版装配负责。只有获准制作后才登记作品。

1. 在 `views/` 下实现独立的 `Node2D` 脚本。在 `ART` 字典中加入 `"房号":preload("相对路径.gd")`。多房可指向同一脚本。保持原房号、数据、`view` 和组件标识。
2. `setup(data, options)` 在地形建好、演员挂载前调用一次。收到本次几何和启动参数的深拷贝，绘制内容放在自己的节点下。演员就绪后如需订阅信号，实现 `observe(room, player, controller, data)`。前三项是当前实例的引用，按只读约定使用，最后一项为数据副本。只观察已发生的事件。运动、碰撞、交互、状态和奖励仍由原系统负责。
3. F6 只切换 `PlayScenery` 和 `PlayGeometry` 的可见性。隐藏时仍保持事件订阅。两种视图都需要的玩法提示继续挂 `DETAILS` 或原演员，不放入随景隐藏的节点。
4. 运行 `python3 tools/room_play/catalog.py` 检查来源、布景路径及注册冲突。登记后对应行增加 `art`，派工按脚本的实际使用房号选择复测。用同一输入实看两种视图与途中切换。下列专项只在测试进程临时挂探针，验 F6 连续性、跳跃回调与重试清理。

```sh
godot --headless --path production --fixed-fps 60 --script res://tests/room_play_art.gd
```

## 复测与派工

```sh
python3 -m unittest discover -s tests -p 'test_room_play_*.py'
python3 tools/room_play/catalog.py --smoke
python3 tools/room_play/brief.py engineer --changed production/game/room_play/library/latch_step.gd
python3 tools/room_play/brief.py integration --changed production/rooms/plains/p07/room.gd --run
python3 tools/room_play/brief.py integration --changed production/game/room_play/run.gd --all --branch-out "$(mktemp -d)" --run
```

`--changed` 可重复。默认打印只读输入、摘要、消费者和 `checks` 命令参数，`--include` 仅补输入。加 `--run` 用临时 HOME 执行各项。涉及 P05/P19 的回放用 `--branch-out` 指向新目录或空目录，默认 `build/room_play/branches`。按需要保留日志和目录。

- `catalog.py --smoke` 经真实入口逐房比对默认与几何开局后往返的 8 帧轨迹，可追加房号。正式房另核视图字段。灰盒轨迹无画面标记，画面仍需实看。P05 东侧哨兵仅坐标微差且不超过 0.01 像素时保留首差输出，再独立启动两次要求精确相等。
- `replay` 字段仅保留开场回放入口。开场全量为 77 条，含连续、失败与对照。P05、P19 用 `branch_replay.py` 专项，P02、P05 或 P19 改动还跑 `room_play_branches.gd`。正式房跑 `room_play_stage.gd` 与受影响房的原版专项。完整清单看 `checks`。技术复测不代签创作验收或设备观察。

自定义输入示例可在同一次运行切换两次。

```sh
D=$(mktemp -d)
printf '[[12,"R"],[18,"RJ"],[30,"F",0,1]]' > "$D/keys.json"
godot --headless --path production --fixed-fps 60 --script res://game/room_play/run.gd -- P02 left "$D/keys.json" "$D/trace.json" capture toggle=10,30
```

按键段为 `[帧数,按键,可选瞄准x,可选瞄准y]`。L/R/J 持续，D/E/F 在段首请求下穿、互动、射击。`capture` 启用视图，`toggle` 用整段从零开始的 tick。灰盒默认跑单房，追加 `chain` 后过门下一帧换房，轨迹的 `room` 标房号，`t` 按房重计。正式房的 d006 走原生转场，`t` 整段连续。
