# 风铃平原可复用行为核对 · M8.5.1

[匿名事实](../../../../tools/m8/data/repertoire.json)取样 16 条。投递只取 `fact`，`source` 留作追溯。本页供专业核对。作者可自由取舍、改造或另想新行为，没有选用数量或搭配要求。

## 已可复用的范围

逐项核过[正式定义](../../../../production/config/world_elements/definitions)中的 `placeable`。六种生物均有[行为注册](../../../../production/game/enemies/enemy_behavior_registry.gd)与[平原物种说明](../../../data/enemies/plains.md)，十种机关与环境对象的 `usable_regions` 均为 `["*"]`。本次只读定义、对象说明、实现和相关测试源码，未运行 Godot，未验证具体场地。下表末列均为待验问题。

生物代码路径相对 `production/game/enemies/behaviors/`。普通攻击共用 `enemy_attack_behavior.gd`，索敌受距离、视线、保护点和并发攻击数限制。预告阶段可能失去目标而收招，观察锁定后会不会改向时要分清是否已经出手。

| 正式定义 | 有依据的反应与限制 | 证据 | 可以怎样试 |
| --- | --- | --- | --- |
| `enemy.diver` | 预告起点锁定当时的玩家位置，冲出后直飞，回巢受实体限制。回程持续受阻可能停住。 | `diver_attack_strategy.gd`、共用攻击逻辑 | 横移多少能让它扑空？能否看清返航？ |
| `enemy.charger` | 沿预告方向冲，不受普通巡逻半径截断，真实墙边或断面能截停。 | `charger_attack_strategy.gd`、[冲锋怪](../../../data/enemies/plains_charger.md) | 提前换边和等它收势，哪种能留下反击时间？ |
| `enemy.ground_fan_sentry` | 地面巡行，停步后预告并扇射三弹，恢复后再走。 | `ground_fan_sentry_attack_strategy.gd`、`fan_sentry_attack_strategy.gd` | 在不同距离能分清扇面空隙与停步动作吗？ |
| `enemy.root_bell` | 玩家接地后才找同层落区，中心和两侧探针须命中同一静态实体，排除单向台。标记固定，预告期实际扣血才可打断。 | `root_bell_behavior.gd` 的 `_ground_target`、`_on_health_changed` | 同一条地表若拆成多块碰撞体，何处会失去预告？ |
| `enemy.chime_target` | 无害轻悬，基础枪空中命中可补射击次数，击散后重凝。没有战斗收益。 | `chime_target_behavior.gd`、[伤害接收](../../../../production/game/combat/damage/damageable.gd)、平原物种说明 | 玩家能从反馈分清补枪与击杀吗？打空后还有再试机会吗？ |
| `enemy.shell_beetle` | 平跑时踩背可使它停步，壳挡弹，露身受击会缩壳，死亡后仍能踩。退路依赖两段向下的预设路径。 | `shell_beetle_behavior.gd`、[甲虫合同](../../../data/enemies/shell_beetle.md)、[专项断言](../../../../production/tests/shell_beetle.gd) | 活体、缩壳和空壳状态下，玩家能否认出可踩面和危险侧面？ |

下列对象说明位于 `docs/data/mechanisms/<定义 ID>.md`。实现路径相对 `production/game/world/`，专项文件相对 `production/tests/`。专项列给出可回查的断言入口，覆盖范围以测试实际检查的状态为准。

| 正式定义 | 有依据的反应与限制 | 实现与专项 | 可以怎样试 |
| --- | --- | --- | --- |
| `platform.windchime_dandelion` | 顶面承载玩家时下沉，离开后回升。受阻时停在上一步，漂移时钟也停。 | `components/world_dandelion_platform.gd`、`carrier_library.gd` | 即跳和久站能否主动选到不同起跳高度？ |
| `platform.shot_rail` | 玩家命中端片，按入射方向选相邻站。方向并列不选，途中和停稳计时内不改站。 | `components/world_shot_rail.gd`、`carrier_library.gd` | 斜射、连发和反向射击时，能否判断为何有受击反馈却没移动？ |
| `switch.pressure` | `occupied` 表达当前受压，`active` 可延迟解除。默认只认玩家，额外重物须明确启用。 | `mechanisms/hazards/pressure_plate.gd`、`hazard_library.gd` | 离开时能从板面和灯看出还剩多久吗？ |
| `hazard.retracting_spikes` | 周期与信号两种模式。预告时尚未伸出，伤害随露出深度变化，时停保留当时的危险。 | `mechanisms/hazards/retracting_spikes.gd`、`hazard_library.gd` | 玩家能否从缩回中的针尖判断安全时刻？ |
| `hazard.explosive_container` | 点燃后按引线期限结算范围伤害，爆后耗尽。启用连锁时新点燃的容器仍各自计时。 | `elements/projectile/explosive_container.gd`、`projectile_library.gd` | 从最近合法射位开火，还能辨认预警并撤出吗？ |
| `zone.environment` | 风场可定向或旋转，独立风速有上限。涡旋用正方形内切圆，中心与圆外无风。 | `components/world_environment_zone.gd`、`traversal_library.gd` | 同样的起跳，经过涡心和擦过边缘时能否预测偏移？ |
| `surface.motion` | 黏地限制步速和加速，冰面削弱制动和反向加速，跳离即解除表面修正。 | `elements/world_motion_surface.gd`、`traversal_library.gd` | 松手、反向走或跳离，对落脚余量影响多大？ |
| `interaction.sound_lure` | 射响或首次踩响。只有合格地面巡逻者能调查，需有可达站位，抵达才计停留时间，受击会退出。 | `elements/perception/sound_lure.gd`、[调查逻辑](../../../../production/game/enemies/enemy_actor.gd)、`perception_library.gd` | 原地久站、再次踏入或被墙隔开时，能看出谁听见并响应吗？ |
| `zone.projectile_drag` | 按弹体类别和阵营筛选，默认覆盖双方普通弹体。重叠取最低速度倍率。 | `elements/projectile/projectile_drag.gd`、`projectile_library.gd` 的 `geometry` | 弹体越过雾边后，玩家还能预判到达时间吗？ |
| `terrain.push_crate` | 人和箱均接地时可从侧面推，停推不滑行。箱体失去支撑会下落，只有落稳且具资格时才提供重量。 | `elements/push_crate.gd`、`hazard_library.gd` | 半途松手、推过边缘或绕到另一侧后，还能恢复通行吗？ |

## 须适配的部分

- **场地与来向。** 甲虫的四个路径点决定两段平跑和两次落差。换地形需重配支撑、净空与落弧。俯冲体要留出真实回程，根铃要核对碰撞体分段。先从玩家最早能看见和最早能开火处各走一次，再反向走。
- **时序与复位。** 承重、路径、信号保持和危险露出分别有自己的状态。改参数后试最坏相位、途中离场、失手重来和再次返回。清场、掉落、跨房持久化须另查接入条件，不能从动作推定。
- **体验判断。** 对照提前处理、未触发、主动借用和移除后的实际走法。若差别只在等待或额外受伤，先改位置和时间。用正式控制器与相机核对预警、落脚和脱身，记录哪种输入可重复得到好处。

## 尚未落地的边界

在本次核对的能力中，声源只能触发有限调查，没有通用的“听见任意落地声后回巢守护”规则。甲虫按路径退避，没有自动寻找任意阶差的能力。风场给玩家施加风速，没有据此证明弹体或生物也随风偏转。这些推演不进入投递事实。如确有新的玩家决定值得验证，可按[原创试作与独审](../../encounter_craft.md#原创行为怎样进入库)先做最小试验，复核后再决定是否接入。
