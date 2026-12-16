# P07 合流参考 · 平原正式行为

只给选后执行主设计师。来自当前正式房源、锁包、Godot 解码和实现核读，未做本轮实走。下表没有指定阵容、波序或场地。房内 `point` 是碰撞体中心，单位为世界单位，时间为秒。生命取平原缺省。时段依次为预警、出手、恢复，实际碰撞与回巢会改变时长。

## 可作波次成员的八种 Definition

| ID | 生命 · 碰撞宽×高 | 实际触发和出手 | 玩家能决定什么，组合时要查什么 |
| --- | --- | --- | --- |
| `enemy.patrol` 巡逻体 | 9 · 28×32 | 速 90，原点左右各 100 内往返，遇沿转向。只靠身体接触，无主动招式。 | 读空隙、跨过或清除。几只隔在远处或不同层可能全程无压力。 |
| `enemy.charger` 冲锋怪 | 14 · 28×28 | 距当前身体 400 内。0.36 / 0.50 / 0.48。锁向后水平冲，速 450，无遮挡约 225，遇墙或断沿收势。 | 诱它通过再换边或提前跳。可见高台玩家也可能触发，冲程不会自动跨层。 |
| `enemy.diver` 俯冲体 | 9 · 28×32 | 巢边二维巡飞，距当前身体 400 内。0.42 / 0.34 / 0.50。预告开始锁住玩家当时的位置，速度取 620 和路程除以 0.34 中较大者，回巢速 280。 | 先诱导锁点再侧移，抓回程。检查顶梁、斜冲和直线返巢净空。 |
| `enemy.hopper` 跃击体 | 9 · 28×32 | 距原点 420 内。0.45 / 0.70 / 0.70。目标横坐标限原点 ±100，沿连续支撑截断，正弦弧高 90，回巢速 100。 | 让出落区或换层。触发距离远大于能扑到的范围，隔坑、高差或低顶可能只剩原地起落。 |
| `enemy.sentry` 单发哨兵 | 14 · 28×32 | 地面定点，距原点 620 内。0.65 / 0.10 / 1.00。锁定方向发一枚，速 240，寿命 2.4。 | 靠遮挡接近或预告后换位。自由飞行约 576，远端可能只有动作。 |
| `enemy.fan_sentry` 飞羽铃哨 | 9 · 22×18 | 固定悬空，距原点 580 内。0.65 / 0.10 / 1.00。三枚沿锁向和左右各 0.18 弧度发出，速 210，寿命 2.2。 | 选遮挡或换层。自由飞行约 462，叠第二扇面时要看实际可穿空隙和可反击位置。 |
| `enemy.ground_fan_sentry` 行枝铃哨 | 14 · 28×36 | 地面速 48，原点 ±72，开火前停步。索敌以原点计，射程、时段和扇面同飞羽，收势期间刷新冷却，随后约 1 秒走位。 | 趁巡行靠近或绕开。窄台会压掉横移个性。两种扇射同场容易同步。 |
| `enemy.root_bell` 根铃 | 14 · 40×48 | 定点，距原点 240 内，玩家落地且中心高差 ≤48。0.85 / 0.16 / 1.20。锁脚下 52×36 脉冲，预告期实际扣血可打断。 | 离开原标记、跳或抢先打断。玩家脚下向下 40 内须命中非单向静态实体，落点左右各 78 的探针还须命中同一碰撞体。拼缝、窄台、载台可能完全不出招。 |

`enemy.chime_target` 浮铃芽为 9 生命、24×28 的空中练习目标，无接触伤害和掉币，约 2 秒重凝。`WorldRoomEncounter.check_sites` 明确拒绝把它写进波次。区域索引还列出跨区定义和首领，不能由筛选命中推断适合普通波次。

## 共同风险

- 除浮铃芽外，活体接触均可伤人。常规主动行为初始冷却 0.6，闲置状态准备起招时，同父节点已有两只活跃同伴处于预告或攻击便暂缓。巡逻接触、收势和在途弹体不占名额。多只同时出现不保证共同施压。对照同一时间段中玩家位置、各自攻势和实际可退落点。
- 起招还查直线距离、保护点、遮挡网络与实体视线。封场波次保护点取 `session.recovery.entry_point`，普通半径 45，根铃 70 且标记另留半宽。常规预告丢失资格会收势，根铃锁点后单独检查保护范围。哨兵从身体到发射点也做实际扫掠，贴墙、近身需复验。俯冲及跃击回巢超过恢复期再加 2 秒仍未回到原点附近可进入 `blocked`。
- 地面出生按踏面顶高减碰撞半高放置，中心横坐标落在平台内且脚底高差 ≤8 才由装配自动贴齐。行走查双脚支撑，跃击寻点每步最多 4，冲锋探前脚。失去支撑后有重力恢复，不能靠生成落差保证它回到原层。飞行体和跃击有效弧线另算。平原装配默认生命 9 / 14，对应初始手枪完整命中约 2 / 3 次。若有合法实例生命覆盖则以实际装配为准。

## 取用与结算

`production/config/world_elements/index.json` 中上述外层 Definition 当前版本均为 1，行为资源版本另计。schema 3 的 `entities` 使用稳定实例 ID、`definition_id`、`definition_version`、`properties.point`。Definition 的默认行为经 `EnemyBehaviorRegistry` 与 `EnemyFactory` 取正式资源，避免另写攻击脚本。用 `python3 tools/room_review/room_production.py detail enemy.hopper --read-contract` 替换所需 ID 核对。

`sites.enc_P07.waves` 每波非空，引用实例 ID，同一实例不可重复。沿用本房整场结算时，对应成员同步列入 `victory_only`，不得再写 `content_bindings.enemy_instances`。普通单只掉落则需要匹配的世界物种与掉落档案。P07 锁包无最低能力，胜利标记 `encounter_P07_clear`，整场 35 币。清完并处理待结算击败后物理解封，落地接近 `site.at` 60 内且无待结算伤害时再主动确认胜利。实测解封与出口资格分开。

## 机关与预组

- 两道不同 `gate.masonry`，均为 `state_scope=attempt`，由 `arena.entry_gate/exit_gate` 独占。不得再接其他驱动、结果目标或预组的铃。当前信号门开战前入口开、出口闭，玩家全身落在触发区且可安全恢复、门可关闭后封场。每波先在实际出生点预警，本房现值 1.1，再同波生成。波间保持封锁。门需接实墙，普通波次不自动获得原生首领的屏边实体。若换重力战闸须两门同型，宽 12–64、高 ≥56，触发区与两门内侧横向各留 ≥24，并等落闸到位。
- `platform.shot_rail` 只认玩家命中端部受力片，同包去重。至少两站，站点相对原点，移动方向取相邻轨段中满足阈值的唯一最高点积。平分、外向无站、移动或停稳计时中不换目标。受阻可停滞，无通用信号输入输出。不能假定敌人弹体会推台或每次命中都会移动。
- `assembly.bell_gate` 是独立风铃门，默认 once 永久开路，timed 等通路清空再关。不能充当战闸控制器。预组用 `WorldElementCatalog.instantiate_definition` 传 `windchime_plains`，保存展开成员、连线和来源，区域许可和状态寿命逐件核对。

## 核读依据

[当次区域用量](uses.json) 只反映已有正式放置和规划，不能证明战中有效性。可在仓库根目录复查。

```bash
python3 tools/work_cast.py P07 --focus enemy.patrol enemy.charger enemy.diver enemy.hopper enemy.sentry enemy.fan_sentry enemy.ground_fan_sentry enemy.root_bell enemy.chime_target gate.masonry@gate_mode=signal platform.shot_rail assembly.bell_gate
```

- [平原正文](../../../docs/data/enemies/plains.md)、[资源](../../../production/resources/enemies)、[注册](../../../production/game/enemies/enemy_behavior_registry.gd)、[通用索敌](../../../production/game/enemies/behaviors/enemy_attack_behavior.gd)、[各行为](../../../production/game/enemies/behaviors)、[支撑](../../../production/game/enemies/enemy_motor.gd)、[装配](../../../production/game/world/elements/world_room_assembly.gd)
- [波次](../../../production/game/content/world_room_encounter.gd)、[封场](../../../production/game/content/world_encounter_arena.gd)、[掉落映射](../../../production/game/content/world_content_room_bridge.gd)、[滑轨](../../../production/game/world/components/world_shot_rail.gd)、[风铃门](../../../docs/data/mechanisms/assembly.bell_gate.md)
