# 同一入口试玩与切景

风铃平原 P01 至 P22 已有正式画面。按 F6 在原位切换美术与灰盒。见[本轮范围与复核](../../../docs/project/worklines/plains_dawn/scope.md)和[实机采集方式](../../../tools/room_play/sunrise/README.md)。本入口独立于默认战役，新画面等用户验收。

在仓库根目录配合 Godot 4.7.2 使用。新检出先运行 `godot --headless --path production --import`。

```sh
python3 tools/room_play/catalog.py
godot --path production --script res://game/room_play/run.gd
godot --path production --script res://game/room_play/run.gd -- P02 left view=geometry
godot --path production --script res://game/room_play/run.gd -- P04 right
godot --path production --script res://game/room_play/run.gd -- P10 d012
godot --path production --script res://game/room_play/run.gd -- P10 d012 H
godot --path production --script res://game/room_play/run.gd -- P22 d595 H
godot --path production --script res://game/room_play/run.gd -- P11 d013
godot --path production --script res://game/room_play/run.gd -- P12 bottom
godot --path production --script res://game/room_play/run.gd -- P12 right W D
godot --path production --script res://game/room_play/run.gd -- P05 right
godot --path production --script res://game/room_play/run.gd -- P19 bottom
godot --path production --script res://game/room_play/run.gd -- P06 d005
godot --path production --script res://game/room_play/run.gd -- P07 d006
godot --path production --script res://game/room_play/run.gd -- P08 d007
godot --path production --script res://game/room_play/run.gd -- P21 d400
godot --path production --script res://game/room_play/run.gd -- P18 d401
godot --path production --script res://game/room_play/run.gd -- P09 d220
godot --path production --script res://game/room_play/run.gd -- P13 d018 W
godot --path production --script res://game/room_play/run.gd -- P13 d017
godot --path production --script res://game/room_play/run.gd -- P13 d019
godot --path production --script res://game/room_play/run.gd -- P14 d221 W
godot --path production --script res://game/room_play/run.gd -- P14 d018
godot --path production --script res://game/room_play/run.gd -- P15 d019 W
godot --path production --script res://game/room_play/run.gd -- P15 d225
```

统一试玩登记 P01 到 P22。不传参从 P01 醒来，使用独立的 `slot=local`，已有该槽进度时续玩。显式选房默认只用内存，启动带 `slot=标识符` 才启用该槽，已存进度优先。原生路径 `user://plains_m13_标识符.json`，Web 键前缀 `gunman_rush.plains.m13.`，不回导 V45。只传房号采用清单默认入口，仍需满足该门的条件。

**P22 风车上层检修台。** 从 P10 东口开始攀登用 `P10 d012 H`，只试上层用 `P22 d595 H`。钩索来源 T18 在试玩范围外，`H` 只模拟独立内存局的回访，不能和 `slot` 同用。顶口 d595 双向核钩索，下返时无需出钩。进房后往右可在东台坐凳，往左跳过舱口，下到地面站稳后按上发起挑战。预警时仍可从底口撤回，双闸落定后封场。击败牧风者后自动结算，零金币。西台的逐风鞋簧需主动领取，可以下次再来拿，领取后不自动装备。默认显示《晨潮》正式外观。F6 在原地切回原生守护者与灰盒地形，战斗、地刺和闸门照常推进。也可用 `P22 d595 H view=geometry` 从灰盒启动。F5 重读本局已提交进度。详见[登顶、撤退与三阶段回放](../../../tools/room_play/crest/README.md)、[上层专项](../../tests/room_play_p22.gd)与[切景测试](../../tests/room_play_p22_views.gd)。

**P08 小镇。** 直接选 d007 从镇西体验，不附赠 P07 战果。需要连战进镇请从 P07 d006 打完两波，确认清算后再向右走。默认显示《晨潮》正式外观。F6 在原地切回用户通过的彩色灰盒，再按一次还原。也可用 `P08 d007 view=geometry` 从灰盒启动。向上互动，交谈和交易是两件事。上街绿板按下加跳进入桥下，走到阶脚朝左上走可重新上街。米拉处取得消息后，跳上北台再互动。上行后向上跳过房界，沿 P12 下口回到镇上。晚归居民沿用原剧情。室内用门进出。详见[小镇回放](../../../tools/room_play/p08/README.md)。

**P21 镇下旧风车院。** 用 `P21 d400` 从小镇井口进入。默认体验《晨潮》正式美术，成画待验收。F6 在原地切回已通过的彩色动态灰盒，再按一次返回正式画面。也可用 `P21 d400 view=geometry` 从灰盒开局。封场后只留两处检修格栅。手枪击中巡航机的上铃 40 次后，等它停机，靠近小铃按上确认胜利，领取 45 金币并开启通往 P18 的东口。详见[实战输入](../../../tools/room_play/tide/README.md)、[胜负与往返实测](../../tests/room_play_p21.gd)和[切景测试](../../tests/room_play_p21_views.gd)。

**P18 旧调律棚。** 用 `P18 d401` 从院门进来。直接试玩只补来路条件，不发上场战斗的金币。走近调律台按上领取共鸣脉冲。未领取时可以原路退回，冲顶会回到顶板。领招后可直接沿固定板跳往 P09，也可瞄准右侧的练习铃，按 Q、手柄 Y / △ 或轻触「脉冲」试招。地面上的蚱蜢能挡住普通弹，脉冲可穿过它，击中练习铃后升台启动。默认体验《晨潮》美术，成画待验收。F6 原地切换正式画面与彩色动态灰盒。也可用 `P18 d401 view=geometry` 从灰盒开局。详见[领招与往返实测](../../tests/room_play_p18.gd)和[切景测试](../../tests/room_play_p18_views.gd)。

**P09 工城引道。** 在 P18 工作台主动领取共鸣脉冲后可经顶口 d011 往返，不要求练习。在 P09 左上落地，靠近门闩按向上互动，开栓后才可从 d008 往返 P08 东街。直接试 P09 默认从 d220 进入，不附赠领招或开栓。向右出界即到试玩边界，G01 未接入。默认体验《晨潮》美术，成画待验收。F6 原地切换正式画面与彩色动态灰盒，也可用 `P09 d220 view=geometry` 从灰盒开始。F5 重开本房，保留已提交的门闩和领招进度，房内送草随重开重置。新建命名槽从正常流程取得战果，不能直选 P18 获取战果。详见[轮板与送料测试](../../tests/room_play_p09.gd)、[切景测试](../../tests/room_play_p09_views.gd)和[镇门接缝测试](../../tests/room_play_p09_seams.gd)。

**P13 回程岔路。** 默认从右侧 d018 进入，回访带爬墙可加 `W`。西口 d017 接 P03 东侧，两侧通行均不要求爬墙，P03 的齿轮 TG02 仍需爬墙能力。断口下的草筐可落脚，再往下经 d019 通 P15。默认体验《晨潮》美术，成画待验收。F6 原地切回彩色动态灰盒，也可用 `P13 d018 view=geometry` 从灰盒开始。F5 保留本局已提交进度，含经 d017 进入的 P03。详见[三口通行测试](../../tests/room_play_p13.gd)和[切景与重入测试](../../tests/room_play_p13_views.gd)。

**P14 旧货闸。** 从工城回平原用 `P14 d221 W`，录制用 `P14 d221 keys.json trace.json world capture W`。仅新建内存试玩可模拟爬墙能力。已有槽按已存进度恢复，新槽不赠 W。默认从 d018 进入，无 W 可试探右口并折返。有 W 时右口仍止于试玩边界，G05 尚未接入。默认体验《晨潮》美术，成画待验收。F6 原地切回彩色动态灰盒，也可用 `P14 d018 view=geometry` 从灰盒开始。F5 重读本局已提交进度。详见[通行与拾币测试](../../tests/room_play_p14.gd)和[切景测试](../../tests/room_play_p14_views.gd)。

**P15 地穴入口。** 默认从上口 d019 进入，和 P13 下口双向无锁。录制带爬墙能力的回访用 `P15 d019 keys.json trace.json world capture W`。从下口反探用 `P15 d225`，不附赠爬墙能力。M01 尚未接入，越过下口止于试玩边界。默认体验《晨潮》美术，成画待验收。F6 原地切回彩色动态灰盒，也可用 `P15 d019 view=geometry` 从灰盒开始。F5 重读本局已提交进度。详见[通行与拾币测试](../../tests/room_play_p15.gd)和[切景与重入测试](../../tests/room_play_p15_views.gd)。

**P12 塔外。** 初访用 bottom，回访用 right W D。参数 W、D 分别模拟壁攀和二段跳，游戏中仍按原键位操作。默认视图为《晨潮》钟塔。F6 在同一现场切换正式美术与已审核动态灰盒。沿用宿主的 `view=geometry` 参数可直接从灰盒进入。进入 Z01 后从前厅原地互动返回。独立体验从 P12 启动，保持同一局，避免 F5 清空内存档。详见[实走样本](../../../tools/room_play/p12/README.md)。

**P10 风车竖井。** 从蚱蜢巢一侧无钩首访用 `P10 d012`，回访带钩索用 `P10 d012 H`。踩住一侧升降板，另一侧就会升起。西岸的容量扣需靠近后主动领取。下行可穿过右板落在腰台，等摆锤让出通路。默认体验《晨潮》美术，成画待验收。F6 可在升降和挂钩时切回原灰盒。详见[首访、下行与登顶回放](../../../tools/room_play/p10/README.md)。

**P11 下沉蚱蜢巢。** 从塔侧进入用 `P11 d013`，从风车侧进入用 `P11 d012`。默认体验《晨潮》美术，成画待验收。F6 同时切换场景与九只蚱蜢的画法。两岸的守岸石读取原复位标记的点亮状态。切回灰盒时，旧标记会显示相同的亮灯状态。镜头继续跟随，跳跃、受伤和取币进度都保留。

**P11 巢穴版存档。** 旧翼兽版的试玩槽如果含 P11 当前房或房间缓存，地形签名不再匹配。保留旧槽，先按上方命令不带 slot 体验，需要留档时用空槽。默认战役不变。

**P04 双孔桥版存档兼容性。** 同版可正常重载。旧 m13 试玩槽若当前房间或缓存中含 v1 到 v4 的 P04 布局，与本版不兼容。请保留原槽。独立体验用 `godot --path production --script res://game/room_play/run.gd -- P04 right`，不加 `slot` 即不读写旧进度。需要续玩可另选未占用的新槽。

P04 双孔桥默认展示《晨潮》美术，成画待验收。上层有四个原地旋转的刺轮，三段地刺贴合桥面。浅色拱与桥墩可穿，深色桥身按轮廓碰撞。金色格栅可以下穿。

A/D 移动，空格跳，下加跳穿单向板，W 或 ↑ 互动，鼠标左键瞄准、松开发射。F6 原地切换默认视图和备用视图，P04、P08、P09、P10、P11、P12、P13、P14、P15、P18、P21、P22 及三间奖励房保留通过审核的动态灰盒。加 `view=geometry` 可从备用视图启动。F5 重启宿主，纯内存从当前入口重新开始，有槽时重读存档。

| 房间 | 实际连通 | 来源 |
| --- | --- | --- |
| P01、P02、P03、P19 | P01↔P02 用 d001，P02↔P03 用 d002，P02↔P19 用 d330 | 本目录同一份 JSON 加《晨潮》布景 |
| P13 | d017 通 P03，d018 通 P14，d019 通 P15 | [原房](../world/P13.json)、[试玩装配](../../game/room_play/stage/p13.gd)、[场景](../../game/room_play/views/loam_dawn/room.gd)、[草筐与风车](../../game/room_play/views/reeve_dawn/room.gd)和[动态灰盒](../../game/room_play/views/p13.gd) |
| P14 | d018 通 P13，d221 暂止于本侧，双向查 W | [原房](../world/P14.json)、[试玩装配](../../game/room_play/stage/p14.gd)、[场景](../../game/room_play/views/glean_dawn/room.gd)、[双轮与风](../../game/room_play/views/rotor_dawn/room.gd)和[动态灰盒](../../game/room_play/views/p14.gd) |
| P15 | d019 通 P13，d225 暂止于本侧 | [原房](../world/P15.json)、[试玩装配](../../game/room_play/stage/p15.gd)、[场景](../../game/room_play/views/spore_dawn/room.gd)、[伞盖与孢子](../../game/room_play/views/gill_dawn/canopy.gd)和[动态灰盒](../../game/room_play/views/p15.gd) |
| P10 | 配重升降板。d012 通 P11，d014 通 P06，d595 通 P22，双向查 H | [原房](../world/P10.json)、[试玩装配](../../game/room_play/stage/p10.gd)、[竖井布景](../../game/room_play/views/weigh_dawn/room.gd)、[机关表现](../../game/room_play/views/weigh_rig/rig.gd)与[动态灰盒](../../game/room_play/stage/p10_view.gd) |
| P22 | 底口 d595 通 P10。可选牧风者战，胜后另领 B28 | [世界文档](../world/P22.json)、[原生首领](../../game/content/world_native_boss.gd)、[切景挂接](../../game/room_play/views/p22.gd)、[风车顶](../../game/room_play/views/crest_dawn/room.gd)与[守护者](../../game/room_play/views/keeper_dawn/room.gd) |
| P11 | 下沉蚱蜢巢。d013 通 P12，d012 通 P10。[回放](../../../tools/room_play/p11/README.md) | [原房](../world/P11.json)、[试玩装配](../../game/room_play/stage/p11.gd)、[正式美术](../../game/room_play/views/nest_dawn/room.gd)与[巢穴灰盒](../../game/room_play/stage/p11_land.gd) |
| P12 | d246 可主动进入 Z01 前厅并返回。西口 d013 通 P11，d016 通 P08 | [房源](P12.json)、[正式美术](../../game/room_play/views/clockheart/room.gd)与[塔外灰盒](../../game/room_play/views/p12.gd) |
| P04 | P03↔P04 用 d003，P04↔P05 用 d004 | [P04.json](P04.json)、[正式美术](../../game/room_play/views/causeway_dawn/room.gd)与[双孔桥灰盒](../../game/room_play/views/causeway.gd) |
| P05、P06、P07 | P05↔P06 用 d005，P06↔P07 用 d006，P07↔P08 用 d007 | P05 用《晨潮》，P06、P07 沿用世界文档和原装配 |
| P16 | P02 西下 d009 双向，生命碎片和 40 金币分别领取 | [试玩装配](../../game/room_play/stage/p16.gd) · [《晨潮》](../../game/room_play/views/treasures/p16.gd) · [井口实录复现](../../../tools/room_play/treasures/README.md) |
| P20 | P19 下方 d331 双向，乘摆篮取失步齿轮 | [试玩装配](../../game/room_play/stage/p20.gd) · [《晨潮》](../../game/room_play/views/treasures/p20.gd) · [井口实录复现](../../../tools/room_play/treasures/README.md) |
| P17 | P04 下方 d010 双向，跨断岸取无忧余音、下谷取小箱 7 金币 | [试玩装配](../../game/room_play/stage/p17.gd) · [《晨潮》](../../game/room_play/views/treasures/p17.gd) · [井口实录复现](../../../tools/room_play/treasures/README.md) |
| P21 | 单屏首领战，d400 通 P08，结算后 d401 通 P18 | [原房](../world/P21.json)、[试玩装配](../../game/room_play/stage/p21.gd)、[场景](../../game/room_play/views/belfry_dawn/room.gd)、[巡航机](../../game/room_play/views/patrol_dawn/room.gd)与[动态灰盒](../../game/room_play/views/p21.gd) |
| P18 | 调律台与共鸣脉冲试招，d401 通 P21，领招后 d011 通 P09 | [原房](../world/P18.json)、[试玩装配](../../game/room_play/stage/p18.gd)、[场景](../../game/room_play/views/hollow_dawn/room.gd)、[乐器](../../game/room_play/views/diapason_dawn/room.gd)与[动态灰盒](../../game/room_play/views/p18.gd) |
| P09 | d011 通 P18，开栓后 d008 通 P08，d220 止于试玩边界 | [原房](../world/P09.json)、[试玩装配](../../game/room_play/stage/p09.gd)、[场景](../../game/room_play/views/quay_dawn/room.gd)、[轮板与送料](../../game/room_play/views/spindle_dawn/room.gd)和[动态灰盒](../../game/room_play/views/p09.gd) |
| P08 | d007 通 P07，d016 通 P12，d400 通 P21，d008 通 P09 | [原生文档](../world/P08.json) 的[街道装配](../../game/room_play/stage/p08.gd)、[正式美术](../../game/room_play/views/town/finished/room.gd)和[双视图入口](../../game/room_play/views/p08.gd) |

三间奖励房通过[视图切换器](../../game/room_play/views/treasure_view.gd)挂两套表现。八块踏板跟随共轴驱动，摆篮从实时载板读取位置，奖励光效根据实际领取记录变化。同次访问切换保留机关相位、敌人状态和拾取进度。用[视图测试](../../tests/room_play_treasure_views.gd)核默认外观、灰盒开局、原地切换与过门重入。

[统一宿主](../../game/room_play/stage/host.gd) 在正式 WorldGameHost 上限制范围。过门、敌人快照、拾取、死亡与重访走普通房会话。锁定门走原生拒绝，允许通行的未接外门止于试玩边界。d223 不含森林首开，P11 经 d013 接塔底，d012 接 P10。P08 将原八房、P12 和首领战串联。[P21 与 P18 实录输入](../../../tools/room_play/tide/README.md)。P12 还接入现有 Z01 接收点。P04 下方入口 d010 已接 P17。直接选门只验入场。此处不替换默认战役。

## 接入已获准的实现

下列约定只描述数据、接口和检查。房间构思、体验、机制选择和画面由创作者决定。只有已选定且获准实装的内容进入技术派工。

- 从灰盒起只用一份 `房号.json`，文件名与 `id` 一致。在[房源适配器](../../game/room_play/stage/source.gd) 的 `EDGES` 登记各实体门号对应的入口名，核对锁包、绑定与实际门段。手操、录制、回放和落脚探针沿用相同房源，正式美术挂接视图即可。坐标为房内像素，原点在左上，右、下为正。点写 `[x,y]`，矩形写 `[x,y,w,h]`。`bounds` 限定相机，`entrance` 指定身体中心，首项为默认入口。需要独立安全站点时用 `landings` 指定，区别于实际越线接收点。用 24×36 身体验证净空、脚底支撑与下一步行动。
- `solids` 含底壳、门下收口及实体平台，`ledges` 为单向板，轮廓用 `vault` 或多段 `walls`。碰撞与绘制读同一份几何。外壳可伸出房界。改动顺序时同步核对 `timber` 中从零起算的实体索引。
- `sides` 每项为 `[门号,门线x,向外符号,登记上沿y,登记下沿y,物理地板y]`，左侧符号为 -1，右侧为 1。`wells` 每项为 `[门号,中心x,门线y,半宽,可选向外符号]`，默认向下，-1 向上。门段不生成实体。正式去向取锁包和宿主范围，`links` 只供旧回放。登记跨度可大于净通行截面。按[制前核验](../../../docs/project/grey_gate.md)从两侧实走中心、偏轴、收口、落脚和复入。
- 敌人与机关共用房内唯一的 `uid`，保留 `player` 与 `none`。移动、换皮时保留 UID。类型用 `id`，行为用 `variant`，外观用 `skin`。查[变体登记](../../game/room_play/library/encounters.gd)与[机关清单](../../game/room_play/library/devices.gd)。普通机关使用 `id, uid, x, y, params`，按正式定义校验属性及端口。正式会话通过 [world_parts](../../game/room_play/world_parts.gd) 装配与提交状态，沿用普通房存档、奖励和反馈。
- [视图入口](../../game/room_play/views/setup.gd) 的 `install_scenery` 设置背景与地表，`install_details` 按 `view` 挂局部动效。正式入口沿用普通房相机。增设局部观察器时在 `DETAILS` 登记脚本。无观察器的基础画法由 `catalog.py` 的 `BASE_VIEWS` 识别。换景只改变显示，保留原角色、镜头、读招、交互和状态提交。
- 已有正式房沿用原版 `bindings.json` 和 `rooms/world/房号.json`，在 `stage/host.gd` 的 `ENTRIES` 登记默认门。核对 `WorldGameHost._install_plains`、对应的原版装配、`stage/geometry.gd` 的切景对象及 `stage/record.gd` 的状态读取。避免复制灰盒或创建第二套世界状态。登记表沿用双引号字典字面量。
- `catalog.py` 校验两种来源的冲突、默认门、视图、入口别名及已声明链接。新增组件时在 `brief.py` 按实际使用条件补 `components`，登记对应复测并补测试。新消费者缺少专项时，`missing_replay` 提示缺口，`--run` 停止。共享路径及无法定位消费者的源文件默认扩到全部注册房。组件迁移、删除或调用关系不确定时，对仍存在的宿主文件加 `--all` 扩测，另核对旧消费者。

## 小镇双视图

P08 使用 [Stage](../../game/room_play/stage/host.gd) 的原生房间路径。进入街道、屋内或恢复进度时创建一次 `TownView`，由 `Finished` 与 `Study` 观察同一个会话。升降台、门闩、炉旁休息和在场角色的判定都由原逻辑提供。此处不叠加通用几何着色层。切换时不重进房、不关闭菜单或重置居民。两间室内保留底图。核对 [P08 专项测试](../../tests/room_play_p08.gd) 和[原速回放脚本](../../../tools/room_play/p08/README.md)。[独立布景](#在同一灰盒上挂独立布景)的 `ART` 登记方法用于 JSON 试玩房。

## 原生房间双视图

P09、P10、P11、P13、P14、P15、P18、P21 和 P22 在[原生视图入口](../../game/room_play/views/world_view.gd)的 `FINISHED` 登记正式布景。装配只生成一次地形和演员，把原灰盒与当前会话交给视图入口。`setup` 读取本次装配后的文档副本，`observe` 绑定同一房间和玩家。整图拍摄使用 `room/PlayScenery._update_layers(bounds)`。`art_selected` 只通知本次装配明确接入的对象。

P09 的[切景挂接](../../game/room_play/views/p09_view.gd)让两套画面共用轮盘、载板、踏片、草捆和门闩。原灰盒在隐藏时仍记录草捆落槽和送达时刻，`MillSound` 始终跟随同一轮盘。可用[连续回放](../../../tools/room_play/harbor/README.md)核对搭轮回镇、抢桥送草和返回试招房。

P10 的 `MillView` 在两种画面下都保留原跟随镜头和提示时钟。`MillMotion` 读取同一套 `P10Rig` 的配重、摆锤与领取状态。见[竖井切换与重入实测](../../tests/room_play_p10_views.gd)。P11 的 `Meadow` 保留物理帧回调。P18 复用[蚱蜢](../../game/room_play/stage/p11_hopper.gd)的同一套行为和双视图。见[巢穴双视图实测](../../tests/room_play_p11_views.gd)。

P21 的[切景挂接](../../game/room_play/views/p21_view.gd)让旧风车院、巡航机与灰盒共用同一组闸门、格栅、弹体和战斗状态。正式画面中，战斗期间暂时隐去地名，让出地波经过的区域。上铃与触屏回复按钮重叠时，按钮局部变淡，触摸范围不变。战后确认提示移到格栅上方，避开右摇杆。已结算的回访只显示静止残骸，位置取自房间的首领停靠点，存档不记录倒地坐标。

P18 的[切景挂接](../../game/room_play/views/p18_view.gd)让两套画面共用调律台、练习铃、升台和蚱蜢。灰盒持续接收命中事件，回放通过 `pulse_hit_id` 核对穿透的弹体。正式视图将未领招时的顶口提示移至顶板右下方，避开连续起跳的角色。F6 切回灰盒或离房时恢复提示原位。

## 在同一灰盒上挂独立布景

[视图入口](../../game/room_play/views/setup.gd) 的 `ART` 按房号选择布景脚本，与 JSON 的 `view` 分开。五房共用 [dawn/room.gd](../../game/room_play/views/dawn/room.gd)，由 `Landscapes` 分派各房远景，共用地表、受光、空气和角色观察。未登记房可用 `Scenery`。P06、P07 仍由原版装配负责。只有获准制作后才登记作品。

P02 的[水岸细节](../../game/room_play/views/waterside.gd)跟随本次 `PlayScenery` 的可见性，在原位切换[麦穗与麦袋](../../game/room_play/views/dawn/canal_grain.gd)和[幼鸟与成鸟](../../game/room_play/library/bell_art.gd)的画笔。两种视图共用教学动作、鸣铃、瞄准与遮井的时钟。F6 切回灰盒或未挂《晨潮》时沿用原画笔。

P03 从谷底用 `P03 d002`，从侧口用 `P03 d017`。[梯田细节](../../game/room_play/views/plumes.gd)随 F6 同步切换[白穗与风铃](../../game/room_play/views/dawn/terrace_reeds.gd)和[两只俯冲鸟](../../game/room_play/library/finch_dawn.gd)。预警、鸣铃和命中反馈由原实例驱动。见[预警中暂停切景与侧口重入测试](../../tests/room_play_p03_views.gd)。

P05 的[两股上升气流](../../game/room_play/views/updraft.gd)在原风区上切换[卷起的细屑](../../game/room_play/views/dawn/eddy.gd)与灰盒颗粒。两种画法和长弧共用原来的 `field_time`。见[借风、暂停切景与重入测试](../../tests/room_play_p05_views.gd)。

[《晨潮》的 `observe`](../../game/room_play/views/dawn/room.gd) 仅在 P19 挂接[井下踏板视图](../../game/room_play/views/dawn/cistern_latch.gd)，读取[原机关](../../game/room_play/library/latch_step.gd)的开盖状态和横档行程，F6 原地切回灰盒时横档照常展开。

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

- `catalog.py --smoke` 经真实入口逐房比对默认与几何开局后往返的 8 帧轨迹，可追加房号。22 房均核视图字段，P22 两次都用清单中的 `flags` 带入 H。画面另行实看。P05 东侧哨兵仅坐标微差且不超过 0.01 像素时保留首差输出，再独立启动两次要求精确相等。
- P10、P22 任一侧变更都会检查 d595 上下行、拒绝与回退，并复测原版过门、牧风者和战败重试。P22 直接使用世界文档和普通房会话，清单不要求专属装配。首领、地刺、正式视图及其专属材质随 P22 派工，共用会话和首领基类变更仍扩到全部房间。
- P04 按[实走样本](../../../tools/room_play/p04/README.md)复测横穿、地刺登高、高空横穿、飞羽铃哨三发与反击、左龛取物下撤、探井和两侧接缝，使用统一宿主。
- `replay` 字段仅保留开场回放入口。开场与支路原始输入均显式带 `legacy` 以复查历史同口径行为。开场全量为 77 条，含连续、失败与对照。P05、P19 用 `branch_replay.py` 专项，P02、P05 或 P19 改动还跑 `room_play_branches.gd`。P06、P07 跑 `room_play_stage.gd` 与原版专项。新入口按影响另跑 `room_play_world_parts.gd`（组件、经济、复访），`room_play_world_seams.gd`（过门、偏轴、写失败）和 `room_play_world.gd`（d005、d006 连续输入与存档）。完整清单看 `checks`。技术复测不代签创作验收或设备观察。

自定义输入示例可在同一次运行切换两次。

```sh
D=$(mktemp -d)
printf '[[12,"R"],[18,"RJ"],[30,"F",0,1]]' > "$D/keys.json"
godot --headless --path production --fixed-fps 60 --script res://game/room_play/run.gd -- P02 left "$D/keys.json" "$D/trace.json" capture toggle=10,30
```

按键段为 `[帧数,按键,可选瞄准x,可选瞄准y]`。L/R/J 持续，D/E/F 在段首请求下穿、互动、射击。`capture` 启用视图，`toggle` 用整段从零开始的 tick。默认走正式转场，`t` 整段连续，`room` 标房号，`crossing` 标过门状态。只有历史输入显式加 `legacy` 才走旧灰盒会话，其 `chain` 按 `links` 换房，不能与命名槽或 P06、P07 混用。
