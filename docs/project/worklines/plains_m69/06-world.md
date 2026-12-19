# M6.6　风铃平原连通核对

**沿用 V45 的 22 房、23 道区内门和 7 道跨区门。** 本轮只检查锁包与绑定表，未改世界或实机。下文的“可达”限于分区和条件推演。接收段只计到对端房号，未计邻区纵深、传送或室内正面门。

## 复核方法与结果

从仓库根运行 `python3 tools/m69/source.py`。读取 `production/config/imported_world/current.lock.json` 指向的 manifest、content 和同目录绑定表。锁定 `world-room-model-45` 的内容字节 SHA256 为 `e84e9d7f71b31c109122051100a830d03cff20636584060d26b7b919ec4205ac`。换包需重新审核。生成的 `build/m69/base.json` 是制图输入，`build/m69/ports.md` 可按门号查双侧朝向、绝对端点和条件。正式输入仍走[世界内容通道](../../../data/world/content_channel.md)。

- P01–P22 共 777 个轮廓点，绑定为 `authored`。区外七房共 164 点，均为 `receivers/` 下的 `placeholder`。29 房逐点对齐地图多边形和施工轮廓，核对了图层、局部原点、范围和绑定登记路径。P02 的绝对原点为 (17600, 18190.2345)，过早取整会错开共边。
- 30 道门的 60 端逐一核对对端、分区、线轴、净长与两个端点，完整落在对应轮廓边上，两侧向外方向相反。另从原地图多边形对每端中点沿法线正负各取 0.5 像素，以射线法核实 60 次内外关系。内存中单改 d400 对端、分区、线轴、局部门段、公共门段或长度，另试门段只部分落在边上，七例都被拒绝。
- 这里只核对了包内开口。绑定状态无法证明实体房间的地形、门面、落脚、镜头或连续游玩通过。包内 `data.encounters[].arena_contract.collision_and_camera_verified` 在 P21、P22 均为 false。P21、P22 整房分别为 2000×725、3000×1700，规划战体仅 1000×500、2250×1275。P22 的 `appearance_contract.main_game_binding.factory_key` 要求 `windkeeper_storm`，仍待实机绑定核对。旧版的低血回程失败见[先前审计](../plains_m6/00-review.md)，本次未重跑 Godot。

## 逐步放行

由 P01 出发，用“房间、分区”作为节点。房内分别检查正反向条件，房间间按门条件和首开侧遍历，发现入口假设靠近后揭示。每行叠加前行状态，按房号去重。选择不去支路的玩家会少见很多房间。

|新增状态或动作|新增可进入房间|累计含接收段|
|---|---|---:|
|基础移动，可探支路|P01–P07、P16、P17、P19、P20、F01|12|
|P07 两段连战胜利，d007 查 `encounter_P07_clear`|P08|13|
|米拉交谈写 `town_arrival`，d016 可上行|P12、P11、P10、Z01|17|
|Z01 检修台写 `heart_inspected`，d400 同查交谈和调查|P21|18|
|巡航机胜利，d401 查 `encounter_P21_clear`|P18|19|
|工台主动领招，d011 查 `intro_active_skill`，无需练习次数|P09、G01|21|
|P09 侧首开 d008，写 `town_east_wicket_open`|两侧可通，缩短返镇路|21|
|假设已带 W 爬墙|P13、P14、P15、G05、M01|26|
|再带 H 钩索|P22、F16|28|
|再带 D 二段跳|P12 高处装备领取条件满足|28|
|假设曾从 F08 侧开栅|F08|29|

W、H、D 的取得房 G08、T18、Y23 均未绑定。本表只验证携带相应状态后的连通性，顺序不作要求。P22 由 H 开 d595，胜利后另领 B28。P12 从低处上悬架需要 W，高藏 `wr_P12_revisit_D` 要 W 和 D。

**回程关键区别。** P12 低台向西经 d013 至 P11，再向西经 d012 到 P10 主轴台，向下经 d014 到 P06 肩台，三门都无条件。P06 从肩台落回驿路的 `reverse_requires` 为空，逆向上攀才查 W。米拉交谈后即能从镇出发绕行，未调查主轴、未领容量、没有 W/H 均可。CAP01 的收据沿用 `wr_P12_primary`，所在房以奖励行的 P10 为准。d009、d010 分别关联低坡、支龛发现事件，靠近揭示与领取独立，不加实体锁。

## 七处接收段

|门|平原端和对端|到达与折返|
|---|---|---|
|d220|P09 右 ↔ G01 左 城外卸货街|门无锁，不重复检查主轴。可先开回镇栓再出区。|
|d221|P14 右 ↔ G05 左 外街折返台|门查 W。无 W 时留在本侧。|
|d222|P05 左 ↔ F01 右 林缘岩阶|前庭可早探原路退。树根背面检查 W，门无锁。|
|d223|P01 左 ↔ F08 右 林缘回廊|只从 F08 首开，写 `forest_slope_return_open` 后双向。|
|d224|P06 左 ↔ F16 右 高冠远眺|门查 H，与本房向上攀肩台分开。|
|d225|P15 下 ↔ M01 上 天然入穴坡|门无锁。由平原来先过 P03 东脊，下探后沿原口上返。|
|d246|P12 右 ↔ Z01 左 停摆主轴前厅|低台现场互动进塔。进厅和调查分开，未调查可返。|

## 交给世界设计者核查的正式字段

以下路径相对锁包 `content.json`，数组记录按身份查找。工作台负责发布，图志不另设世界格式。

|对象|字段与兼容要求|
|---|---|
|身份与命名|`data.regions[].id/name`、`data.rooms[].id/name/region/map_layer/role`，核对同房 `experience.name` 与涉及地名的指路文字。保留 ID、前导零、显示名称的区别。按表和 ID 引用，同名装备键不能代替房号。|
|范围与轮廓|房间 `rect`、`navigation.polygon`、`navigation.label_anchor` 用地图单位。两轴取 `authoring.construction_scale.x/y`，本包均为 500。`authoring.construction` 下 `local_origin_map` 乘 500 再加 `outline_world` 的每个局部点，须与地图多边形乘 500 逐点相等。局部范围取 `bounds_world`。|
|共边|取 `data.doors[].id/a/b/connection_type` 和 `door.axis/fixed/start/end`。v 固定 x、左右穿越，h 固定 y、上下穿越。两房 `navigation.boundary_contacts[].edge_id/door` 及 `authoring.construction.doors[].id/other_room/kind/axis/zone` 须回指一致。局部 `opening_world` 两端加原点偏移须等于 `shared_layer_opening_world`，净长核对 `clear_span_world`。|
|通行条件|门行 `requires` 全满足，`one_way_from` 是首开侧，`unlock_flag` 记永久开启。核对可选 `zone_by_room`、`discovery.runtime_plan.physical_requires/reverse_physical_requires`。房内查看 `zones[].id`、`default_zone`、`zone_links[].from/to/requires/reverse_requires`，保留逆向条件。|
|状态与授予|查 `data.flags[].id`、`data.abilities[].id/room/event`、`data.events[].id/room/zone/requires/permanent/automatic_on_entry`、`data.encounters[].completion_flag/reward_refs`、`data.rewards[].id/room/zone/requires/existing_world_event/reward_key/permanent_unique`。按实际存在字段核对位置、触发、收据和复访。另有 `excludes` 时其中任一命中即排除。|
|跨版本|保留 `world_id`、协议 `schema_version` 与内容 `content_version` 的区别。删除身份时核对 `migration.from_bundle_sha256` 与 `migration.removals`，说明原因、替代与存档处置。游戏端另核 `bindings.json` 的 `rooms.<房号>.document_path/status`，内容发布不会自动改绑定或迁移存档。|

## 跨仓库改图评估样例

提交讨论时附基线版本与包哈希、玩家问题与证据、两房和门号、旧值与拟议值、首访及逆行影响、保留原图的做法、需要复测的路线与回退办法。若确需移动开口，同附两端局部值、同层公共值和受影响的绑定。下面按本页基线评估一例。

**d017 是否也要加 W？结论为保留。** P03 主路高处看似能跨进 P13。原包 d017 是普通竖门，公共 x=21750、y=17900–18300，对应 P03 右侧 x=1400、y=1250–1650 和 P13 左侧 x=0、y=550–950。原 `requires=[]` 若改为 `["W"]`，会重复检查 `P03_link_1` 已约束的正向攀岩，还会挡住从 P13 回东龛后可直接落回主路的无 W 逆行测试。TG02 另有领取条件。保留门和分区数据，优先在 P03 用可辨的岩脊与回落面解释方向。后续实机分别测无 W 从主路不能绕进东龛、带 W 穿门并折返、无 W 从东侧测试起点可退但不能领齿轮。本例没有提交改图或切换锁包，无需回退。
