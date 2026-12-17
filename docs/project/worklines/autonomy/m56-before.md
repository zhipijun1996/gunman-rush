# M5.6 · P06 制前系统独审

基线 `3620b06f7`，对照 `build/m56/direction.md`，另核已授权箱画差异 `05544381e`。**建议扩展现有物种，保留自由通行、两段下降实触与谷底回岸。** 以下为静态制前意见，路径自 `production/` 起。当版实机、视听及接入复核未验。

- **生物与战斗。** `rooms/world/P06.json#beetle` 经 `EnemyBehaviorRegistry`、`EnemyFactory`、`WorldRoomAssembly.spawn_enemy` 进入 `room.creatures`。现有根碰撞层为零，`Shell` 只挡弹，`shell_beetle_damageable.gd` 全拒伤，定义仅 1 HP。`PlayerProjectile._move_swept` 从实际碰撞体找 `Damageable`。分清硬壳与可射弱点，后者走 `FrameDamagePolicy.bind_damageable` 单一血量，实枪证实挡弹无收益、首次弱点击中能缩壳与复起、后续可击杀。隔离 `EnemyActor._accepted_hit` 击退和技能硬直，防止移走踏面。
- **工程与视听。** 复用 `DemoContactEmitter.contact_test_provider` 与怪物伤害节流。甲虫原点在足底，居中矩形会错位。保留 `shell_beetle_behavior.gd` 下降先行和 `_descent_tick` 去重。分测踏面边缘、侧撞、下顶、主动下穿、缩壳贴身复起及出生重叠。真实跟镜核第二落差危险出现前已见腹足和退路。由 `shell_beetle_presentation.gd` 跟随已接受事件，核挡弹、缩壳、探头及死亡无重播。
- **世界与集成。** `OrdinaryRoomSession.open → _remember_creature` 的 `story_hosts["P06/beetle"]="done"` 只表惊动，旧档须还原谷底活背。建议死壳另记实例事实，提交失败可重试，跨门、玩家死亡和继续游戏仍可踩。`EnemyActor._on_death` 停止物理，起点或任一跃落击杀都须保证当局和复入有回程，防悬壳或缺台。路径终点为 (1818,1680)，西岸高 160。用初始枪实走谷底借活背和死壳回岸，不强杀、不硬吃伤。改房源若影响 `WorldRoomDocument.save_identity`，需核 `WorldRoomSaveRevisions.restore_reviewed_rooms` 的主房和邻房缓存、钱包、票及散币位置，继续游戏不改盘。
- **遭遇与奖励。** 保留 `WorldContentRoomBridge.prepare`、`WorldRoomEncounter.check_sites` 和仓库 `tools/content_channel/sync.py` 对掉落与波次的排除。勿接普通 `_defeated`，它会触发装备击杀、读取敌人钱袋并写战斗快照。核无击杀收入、无刷能量，P07 连战照常。
- **宝箱。** `05544381e` 已将 `coin_chest_sprite.gd` 默认图切到 dawn。`WorldCoinChest.bind_session → open_chest` 仍按原值分档、提交实币，`OrdinaryRoomSession._collect` 拾后入账。P06 的 35 和 12 均属中档，另取小、大档核开闭、遮挡、余币重载与防重领。

换人复核建议重跑 `tests/{shell_beetle,shell_beetle_room,m55_lab_test,plains_hazard_returns,plains_p06,plains_p06_coins,world_coin_chests,m5_host_saves,plains_p07}`。区分旧试验的全程无伤、拒伤断言与仍有效的镜像、写失败、落脚和旧档契约。沿[上版接触记录](m55-after.md)复测同一落点跳与不跳，再对照无枪击直穿和缩壳穿行。
