# M5.5.0 · P06 制前系统独审

基线 `653c4c667`，仅静态追查，接入当版实机未验。按本轮授权保留无伤可踩的伏壳甲虫，母鸟喷出五枚可拾金币。[旧取舍](return-gift.md)的抵巢入账、头顶加五和 [26 组试验](../../../../tools/m51/encounter.md)的换怪、静石对照均不能签收新版。以下路径以 `production/` 为根。

## 接入分工

- **生物与工程新入库。** 基线 `rooms/world/P06.json` 的 `beetle_step` 是高板。甲虫由 `WorldGameHost._install_plains` 挂入 `rooms/plains/p06/room.gd` 后另建 `hazard.gd`。改由房源实例 `beetle` 配路径，经 `enemy.shell_beetle` 定义、`EnemyBehaviorRegistry`、`EnemyFactory` 和 `WorldRoomAssembly` 实际装配。移除旧驱动、碰撞和重复绘制。保留触发提交 `story_hosts["P06/beetle"]`、失败待机、回访直接落定。单向支撑沿用玩家下穿规则。
- **世界与遭遇需同步改校验。** `WorldContentRoomBridge.prepare` 会拒载未绑掉落的普通敌人，`WorldRoomEncounter.check_sites` 可把新种误收进战斗。与仓库根 `tools/content_channel/sync.py` 一起明确非战斗物种，拒绑战利品和波次，保留普通敌人缺绑定拒载。绕开 `spawn_enemy` 默认受击、接触伤害、击杀收益和敌人快照。
- **工程与集成复用散币。** 乘篮、落巢、母鸟动作和喷射方向留在 `p06/ferry.gd`。扩展 `WorldCoinDrops.create_units` 和 `PlainsLootMotion.units`，默认保持宝箱和敌人面额。用 `WorldServices.drop_candidate` 同次提交团聚、`income:P06/reunion` 与五个独立的一金掉落，钱包不动。由 `OrdinaryRoomSession._collect` 逐枚提交拾取票、入账和删币，`capture_live` 保存余币，`sync` 恢复。旧已领票禁止重发，仅团聚无票者回巢补喷一次。

## 换人复核

1. 从正式世界进房，核唯一实例及另配路径。实走低路、逆向、高路、迎面让停、踩背借高、落坑脱身及下穿。验证射击无击杀收益，写失败、死亡、复入和旧档恢复无重影。回归练习靶与战斗敌人。
2. 单独落巢、只乘篮不发币。核抵巢前后中断、写失败重试、立即下穿、零拾或部分拾后跨门和继续游戏。逐枚核余额增量与余币之和为五，已拾不回生。回归原两箱 35、12 及敌人掉落。
3. 视听核 `rooms/plains/audio/sound.gd` 的旧甲虫预载与观察点迁接，回归共用入口 P07。同版原速核让停收腿、两次落地、团聚、散币与拾取反馈，失败及重载不空播。删除旧 `visual/stage.gd` 飞币、加五和定时收币声。音效有节流，以拾取票核数量。
