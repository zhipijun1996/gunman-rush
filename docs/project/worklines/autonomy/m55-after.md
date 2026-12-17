# M5.5.5 · P06 / P07 接入后系统独审

**系统接入通过，未见阻断。** 对照[制前意见](m55-before.md)，核对 `653c4c667` 到 `339c0da16` 的 production。当版 P06 已由正式房源装配无伤可踩甲虫，由掉落系统保管五枚归巢金币。P07 沿用双波连战和确认领取。以下仅签系统行为。原速观感、混音和移动设备表现未在本审验收。

## 从正式入口复现

Godot 4.7.2，`--headless --path production --fixed-fps 60 --script`，独立档，逐项运行。独测日志在 `build/m55/post/`。P07 两脚本与 `shell_beetle_room` 使用官方版引擎，余项用项目 sd1 版。脚本取自 `production/tests/` 或日志同目录，实房探针用指定位置或存档缩短进场。

- `plains_p07.log`、`plains_p07_retry.log`。WorldShell 新开档步行取枪，跳至 P06 东口后实过 d006。两次预警、两只加三只、波间双闸和镜头均正常。第二波接触死亡回休息点，无胜利票和金币。重进从第一波开始。五只全倒只抬闸，射铃无款，未确认过 d007 被退回，原指可反向。东台交互才得 35，重复交互、过 P08 回访和继续游戏均不重发。实际提交在 `WorldRoomEncounter.confirm → _commit_victory → WorldServices.earned_candidate`。
- `shell_beetle_room.log`。另配镜像路线可装配，错误路径、覆写血量、绑掉落和塞进 P07 波次均被拒。旧 v45 主房和 P07 邻房缓存经 `WorldRoomSaveRevisions.restore_reviewed_rooms` 核签，保留散币位置、钱包、票和惊动记忆。继续游戏不改盘。写失败保持待机，重试后存记忆。旧已惊动者复入直接落定，战斗快照为空。
- `foothold.log`。P06 高路未惊动，迎面停在 x≈2046，射击无击杀收益。玩家在坑底等两跳落定，无伤、无推挤。可从下方跳上、下穿、重上，借背跳至西岸。**下穿后抢跳有时间边界**。首测 `immediate.log` 的即刻重登和后续离坑断言失败。复测记录到触底时 `PlayerMotor._advance_drop` 的通用 0.20 秒碰撞例外尚余 0.05 秒，此刻起跳会穿回坑底。例外结束后重跳可站稳并离坑，保留现行下穿规则。
- `post.log`。双铃已开、47 金测试档，单独落巢、仅乘篮或写入阻塞均无散币。解锁写入后只喷一次。喷出后立即关闭世界宿主，同进程从磁盘继续，五个独立 ID 和 47 金原样恢复，无重喷。拾三枚为 50 金，注入致死伤害并复活后仍为 50 金，同两枚未拾。回巢扫清后为 52 金、零余币、五张拾取票。
- `practice.log`、`content_channel_room.log`。复跑 P18 练习靶用例，确认实际脉冲仍可命中靶子。P04 绑定夹具中实弹击杀、按既有配置掉落、实拾和重载均通过。

## 实际消费者与回归

- `rooms/world/P06.json#beetle` 经 `EnemyBehaviorRegistry`、`EnemyFactory`、`WorldRoomAssembly.spawn_enemy` 分入 `room.creatures`。未注册接触伤害、击杀或战斗存档。普通敌人漏绑仍被 `WorldContentRoomBridge.prepare` 拒载。`OrdinaryRoomSession.open` 沿用已发行的 `P06/beetle` 键，绑定 `_remember_creature` 提交惊动记忆。旧房内 hazard、重复绘制和声音观察点已移除。
- `p06/ferry.gd::_settle` 由 `room.remember` 同次提交团聚、`income:P06/reunion` 和五枚一金。定向速度只用于这次发币。`WorldCoinDrops.can_collect → OrdinaryRoomSession._collect → collect_coin_candidate` 按 ID 提交拾取票、加钱并删币。`capture_live` 回写余币，`sync` 按所属房恢复。
- `WorldGameHost._install_plains` 仍为两房挂共享 `PlainsSound`。P07 的封闸、来袭、拒行和绞盘观察点保留。甲虫由物种表现监听，实测让停切到 tooth，两次落地分别选用 plank 的 0.92、0.68 音高。归巢成功才触发合鸣和 `play_scatter`，母鸟动作跟随提交，旧假币和定时入账提示已移除。实测写失败、刚读档时散币声计数均为零，成功时一次。拾三枚时 `GameAudio` 接受两次收币声，符合节流，金额按票核算。
- 交叉核对同版 `build/m55/parallel/<脚本名>/test.log`。`m5_host_route`、`m5_host_saves` 覆盖 P05 至 P08 的主路、回退、旧存档及唯一房间挂件。`plains_p06`、`plains_p06_coins` 覆盖两箱 35、12，实敲双铃，起飞及喷前死亡，立即下穿，散币零拾与部分拾跨门，旧直付票防重发，仅团聚无票补发，拾取写失败及 B01。`shell_beetle`、`m55_lab_test` 补查镜像、换地形和拒伤。`world_shell_flow`、`world_play_hud`、`world_gamepad`、`playable_world_audio` 均通过。

## 61896db08 下降接触修正附记

**差异复核通过。** 初审未覆盖第二段下降途中抢跳，旧版曾在第 394 拍踩到上一拍的壳顶。对照 `build/m55/revision/contact.md` 及 `build/m55/gameplay/revision1/{no,yes}/contacts.csv`，修正后两路第 394 拍脚底距新壳顶 3.716，仍下落。第 395 拍才实触，第 396 拍原输入继续下落，加跳分支起跳。两路均可离坑。这与落定后主动下穿的 0.20 秒规则是两件事。

- 相对 `339c0da16`，production 只变更 `shell_beetle_behavior.gd` 和物种测试。正式 P06 独测 `build/m55/post/timing.gd`、`timing.log`，sd1 无画面 60 Hz，145 项检查通过。实测行为、玩家、甲虫 Actor 物理优先级依次为 −1、0、200。仅两段下降提前更新并刷新壳体变换，`_descent_tick` 按实例挡住当拍稍后的 `advance`，包括切回冲刺和落定的当拍。追踪每个活动帧，时钟均只走一步，下降各用 18、23 拍，两次落地事件各一次。另设落速和起点，首次掠过旧壳顶无落地，下一拍实触才触发一次玩家落地。
- 两段下降分别插入全树暂停、停用 Actor 物理、关闭玩家控制，每种各四拍，位置和时钟均不变，恢复后落定在 (1818,1680)。行为继承 Actor 的暂停模式，仍检查会话和玩家存活。`rooms/` 正式房源仅 P06 放置此种。它在 `room.creatures`，`EquipmentField.set_target_time` 不会将敌人减速写给它，野生动物也不受冰缓。本次未更改通用 Actor、玩家、其他物种或 P07 装配。
- `build/m55/recheck/<脚本名>/test.log` 中 `shell_beetle`、`shell_beetle_room`、`m55_lab_test`、`plains_p06`、`plains_p06_coins` 均通过。未变的 P07 战斗、持久化和共用视听沿用上文证据。本次未复验画面、听感或其他进场速度。
