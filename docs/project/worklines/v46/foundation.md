# 《失序之钟》V46 开发地基

**M4.3.0 继承审计与 M4.3.1 独立运行已完成。** 当前可从正式标题进入 P01。地图、角色运动、战斗参数、关卡和美术保持 V45 基线。V46 首轮体验验收从风铃平原的一段完整往返开始。

- 开发分支 [v46/develop](https://github.com/zhipijun1996/gunman-rush/tree/v46/develop) 使用 [production](../../../../production)。运行隔离提交 [c3882281d](https://github.com/zhipijun1996/gunman-rush/commit/c3882281d)，设计索引与回归提交 [d894eb7b5](https://github.com/zhipijun1996/gunman-rush/commit/d894eb7b5)。
- 完整还原点 [archive/v45-1948a532f](https://github.com/zhipijun1996/gunman-rush/tree/archive/v45-1948a532f)，原始提交 [1948a532fff94dddc092b031530e2f06b14c0833](https://github.com/zhipijun1996/gunman-rush/tree/1948a532fff94dddc092b031530e2f06b14c0833)。需要对照时用独立工作树检出这个提交。仓库根目录的旧平原工程和线上 M4.2 原型仍各自保留。
- [世界锁](../../../../production/config/imported_world/current.lock.json) 仍为 `world-room-model-45`。V46 是开发线版本。每次升级内容先比较分区、连接、状态、已发存档和绑定，再复核[基线](baseline.json)与[行程](journeys.json)。不要为了通过检查直接抄新哈希或更新预期。

## M4.3.0 继承审计

### 玩家能去哪里

16 区共 323 间。P01–P22 有完整房源。F01、F08、F16、G01、G05、M01、Z01 只有跨区接收段，不能代表区域已经可玩。其余 294 间保留设计数据。地图定义 408 条共边和 8 条独立室内连接。当前 30 条有双侧房源，其中 29 条走边界，P12 与 Z01 之间的 d246 是真实塔门，双侧交互。8 条独立室内连接还没有双侧房源。

把 151 条房内连接一起计入，共得到 465 个可分析的位置。房间尺寸按原始轮廓、局部原点和横纵同一比例换算，目前每地图单位 500 世界单位。检查双方的开口端点、跨度、方向和类型。P21、P22 是独立单屏首领战，在保留范围内按战斗边框投影接缝。禁止借这个例外把普通房随意压进单屏。

当前地图的 W 爬墙在 G08、H 钩索在 T18、D 二段跳在 Y23、Q 反冲无敌在 K12。这些是规划位置。117 个事件、186 项奖励、25 场遭遇、60 项装备、19 个 NPC、5 条任务和两个结局均需按实际消费者逐项确认。独立的[绑定表](../../../../production/config/imported_world/bindings.json)负责标记可装配部分。

### 继续用什么，重做什么

| 层面 | 决定与依据 |
| --- | --- |
| 输入与动作 | 沿用正式输入配置、触控、手柄、校准、PlayerMotor、瞄准、反冲、受伤和空中动作。空中击中敌人时仍在空中才触发动作恢复，同一移动射击只结算一次。后续关卡先验证能否察觉并利用这一点。 |
| 敌人和机关 | 保留 113 个定义、63 种行为及原生首领宿主。55 个机关定义含 8 个预组。38 个敌人定义与地图 35 个物种口径不同，32 个物种已有绑定。重载运矿机、齿缝爬机、主轴巡卫尚未绑定。规划里的 81 组敌群只作预算。 |
| 设计消费 | 在 22 间房用 Godot 展开得到 293 个实例、34 种定义，含 7 种敌人定义。可追溯的配重对和风铃翻桥预组各一组。不能由此推断难度或趣味。先验证换位、回收、取舍和恢复，再决定是否需要新对象。 |
| 进度和经济 | 沿用事件、存档事务、掉落、装备和永久奖励的既有所有者。开闩、发现、清场、拾取分别验证来源和重进状态。走过一条图上的边不会自动获得任何状态。 |
| 画面和声音 | 保留动画对时、碰撞、受击提示、音效触发与相机接口。production/assets 在基线有 1,917 个跟踪文件，约 169 MiB，含导入元数据与制作源。保留许可、来源和原件。选用旧图要在实景核对接地、轮廓、玩家可读性和动态遮挡。风格与最终画面待单独定稿。 |
| 需要重新制作 | 重做欠缺决策和回访变化的路线。M4.2 的房号、交互切换、平台布局、临时镜头与脚本通关结果留作对照。没有把原型的一键过关、镜头或地图覆盖到正式工程。 |
| 需要补证 | 旧制作记录在 P02、P03、P04、P05、P06、P07、P16、P20 缺少结构化设计说明。先看相邻房实际玩法，再补可验证的意图。旧评分、素材数量、自动通关都不能替代首次试玩。 |

复查单个对象用 `python3 tools/room_review/room_production.py catalog`，实际用量用 `python3 tools/room_review/room_production.py usage`。资产计数来自 `git ls-files production/assets`，不能当作下载体积或授权结论。

## M4.3.1 运行与检查

Godot 4.7.2 gunman_sd1 开启 [production/project.godot](../../../../production/project.godot)。应用目录 Gunman Rush V46。存档和设置分别为 `user://playable_world_v46.json`、`user://player_settings_v46.json`，浏览器键前缀为 `gunman_rush.rebuild.world.v46.` 和 `gunman_rush.settings.v46.`。Android 包名 `org.gunmanrush.v46dev`。V46 默认开新档，不扫描旧槽。历史迁移由兼容测试显式开启，未承诺导入玩家的 V45 进度。

### 下一次开工

在仓库根目录执行。前六条只用 Python 标准库，房号可换为其余任何规划房。单房默认从默认分区出发，也可以指定如 `P06/P06_windmill` 的确切位置。

```bash
python3 tools/v46.py check
python3 tools/v46.py audit
python3 tools/v46.py room P06
python3 tools/v46.py journey mill
python3 tools/v46.py route P06 P10 --bound --flags W
python3 tools/v46.py route P10 P06 --bound
python3 -m unittest discover -s tests -p test_v46_foundation.py
python3 tools/setup_environment.py --engine-only
bash tools/godot.sh --headless --path production --import
python3 tools/check_ordinary_rooms.py
python3 tools/check_content_channel.py
python3 tools/check_docs.py
```

`route` 默认查规划图，加 `--bound` 限定到已有房源与双侧连接，包含接收段。查询只处理固定状态、正反向分区条件、连接条件与已提交的解锁标志。报告最少连接步数的一条路线。没有推演区内跳跃、交通站、敌人、存档变化或首次开闩动作。规划层给出的路径还需真实控制器与反例验证。

`check` 已接入普通房检查。行程中的路线是当前锁包下的回归预期，`null` 表示给定状态下应无路径。问题、方案与推翻方案的方法属于待测创意。引用的机关和敌人来自实际房源。旧对象被更换时应重新判断设计假设。打包按绑定表核对实际文件、版本和到达点，防止丢失原有房源或多装开发资源。

### 这次验证覆盖

- 16 条路径预期覆盖风车肩台单向能力要求、P07 清场、田渠往返及东街门闩。8 组 Python 测试包含 323 间房的上下文生成和故意破坏接缝、门型、锁包、受限路径等反例。
- 锁定引擎分批跑完普通房脚本列出的 76 组套件，另测触控开局与 P02。世界接缝 163 项，29 份房源共 60 个到达点，检查真实落地碰撞。两次独立进程验证新档、继续、设置和旧槽哨兵。内容目录、经济、房源通道通过。
- Android PCK 加载检查覆盖 22 间完整房源和 7 个接收段。未安装 APK，未测移动浏览器、设备热量、帧率、真机触控与盲玩。尚未发布新试玩。

## M4.3.1A 美术交接

[画册、视觉决策、源图与分层试装复现](art.md)。试装与正式房间数据分开。

## M4.3.2 跨房动态试装

[实机路线、复现方法与限制](motion.md)。d006 允许连续步行，其他接缝仍使用原有输入交接。

## M5.0 风歇之时

[三室玩法、美术、实机证据与复现方法](afterwind.md)。优先验证这段回环第一次游玩的表现，暂停原定 M4.3.3。

## 保留的对照问题

验证原有敌人与机关能否让玩家主动换位，M4.3.4 再固化能复现的体验检验。M4.4 才进入正式片段重排。

首轮要观察玩家是否记得风车肩台，是否会为了下一次空中行动暂时留下一个目标，清场后是否认得回镇的路。移走关键压力源、禁用主动反冲或走普通跳跃路线做对照。若行为没有变化，优先改空间和时机。休息房、迷路后重新辨向的房间、安静的奖励房各有职责，不要求每一间同时有战斗、谜题和精密跳跃。
