# 世界内容接入

世界、路线、剧情、任务和经济在[世界工作台](https://clock-world-explorer-1117.zhipijun1996.chatgpt.site/)迭代。工作台发布带版本和哈希的内容包，开发时明确导入一个版本；游戏运行时只读取仓库内已锁定的包。

## 数据归属

| 内容 | 归属 |
| --- | --- |
| 区域、房间身份与范围、共边门洞、能力与事件资格 | 工作台内容包 |
| 对白、任务步骤、NPC身份、奖励身份 | 工作台内容包 |
| 商品、目标等级强化价、独立敌人掉落档案、一次性散币 | 工作台内容包 |
| 实机地形、材质、机关实例、敌人种类、数量与摆放、入口与镜头 | `production/` 的 schema 3 房间 |
| 内容身份到实机定义、房间文档的绑定 | `production/config/imported_world/bindings.json` |
| 战斗、拾取、支付、永久进度和保存 | 现有游戏所有者与正式世界宿主 |

正式工程使用每房的 `authoring.construction` 确定局部范围和门洞，以锁包 construction_scale 为准，v45 每地图单位对应 500 个游戏单位，两轴相同。schema 3 文档的 `bounds` 对齐 `bounds_world`，门面和 `span` 对齐 `opening_world`。平台、怪物和落脚台由房间作者在这个范围内放置。门线的轴标记描述线的走向；真实角色沿垂直于这条线的方向跨房。房间内的碰撞、平台尺寸与怪物出生点使用局部游戏单位。内容包描述尚未施工的房间是合法的；请求装载该房时必须有明确的实机文档绑定。网页敌群是规划建议，实际布怪种类、数量和位置由 schema 3 房间设计决定，不以建议数作为上限或自动填怪配额，也不要求实机组合属于本房的规划敌群。

训练钟靶和[伏壳甲虫](../enemies/shell_beetle.md)独立放置，不绑定掉落档案，不计入敌群预算、遭遇波次或清场。甲虫能造成接触伤害，也能被击杀。玩家可以直接踩背通行，死亡后空壳仍须支撑回程，因此由房间单独保存惊动和死亡进度。

仅结算胜利奖励的敌人必须进入本房遭遇的实际波次，并列入 `victory_only`。普通敌群总金币只用于估算，实际游戏按每只死亡生成掉落、实际拾取后入账；`coin_each`由独立的 `enemy_drop_profiles` 提供。网页探索存档不作为游戏存档导入。

## 固定协议

协议格式为 `clock-world-content`，`schema_version: 1`，世界身份为 `clock-world`。`content_version` 标识设计内容版本，与协议版本分开。发布链为：

1. `exports/channel-v1/latest.json`：开发期发现当前包，声明不可变 manifest 的路径、大小和 SHA256。
2. `exports/channel-v1/releases/<SHA256>/manifest.json`：声明 `content.json` 的原始字节大小和 SHA256、源模型哈希、版本及表计数。
3. 同目录 `content.json`：结构化数据、条件语义、所需实机绑定和显式身份迁移声明。

房间、门、任务、奖励和人物等身份保持稳定。普通数值修改和增量内容可沿用协议；删除既有身份必须列明对应旧包、删除原因与替代身份。迁移声明记录设计身份变化，不自动改写玩家存档。

[contract.py](../../../tools/content_channel/contract.py)是生产者验证器的同字节副本，权威源位于工作台的 `tools/content_channel/contract.py`。协议修改时同步生产者和消费者，更新对应检查；不要分别手改两份不同规则。

条件数组 `requires` 表示全部满足，`excludes` 表示全部不具备；`equipped:<ID>`检查装备状态。位置、首次开侧、反向房内资格、剧情可见性和完成资格各自保留，不把这些不同含义合并成一个布尔门槛。

## 导入与回退

在仓库根目录运行：

```sh
python3 tools/content_channel/sync.py --check
python3 tools/content_channel/sync.py
```

第一条只检查拟更新内容，第二条明确导入。指定固定版本时使用完整 manifest URL，并可加 `--expect-sha`：

```sh
python3 tools/content_channel/sync.py --manifest <固定版本的HTTPS-manifest地址> --expect-sha <内容SHA256>
```

离线包与回退：

```sh
python3 tools/content_channel/sync.py --package /absolute/path/manifest.json
python3 tools/content_channel/sync.py --rollback <已导入的内容SHA256>
```

导入器仅允许当前工作台的 HTTPS 通道地址，拒绝跨域重定向、路径逃逸、不支持的版本、错误哈希、悬空引用和未声明身份删除。网络失败或校验失败时原锁保持。包先完整写入不可变目录，最后原子替换 `current.lock.json`；重复导入同一个包不重写锁。回退时同样会检查登记房间的施工尺度、门线和内容引用。需要游玩 v27 时，从保留旧房与原数据锁的[冻结提交](https://github.com/zhipijun1996/gunman-rush/tree/24e5957206d3e966e7c7a9e98ce4982fb28c2a8b)启动。

导入结果写入：

```text
production/config/imported_world/
  bindings.json
  current.lock.json
  releases/<SHA256>/manifest.json
  releases/<SHA256>/content.json
```

导入不覆盖 `bindings.json`、房内地形、美术或玩家存档。提交锁与对应内容包后，构建和运行使用同一版本，断网也可读取。程序启动不会追随远端 `latest.json`。

## 运行时读取

[WorldContentCatalog](../../../production/game/content/world_content_catalog.gd)负责本地校验、索引与只读查询。所有结果包含 `ok`；失败返回具体 `error`，不默默使用旧默认值。失败加载不会替换已经加载的有效 catalog。

| API | 结果 |
| --- | --- |
| `load_locked()` | 核验锁、manifest、字节SHA、版本、计数和引用，再安装目录索引 |
| `table(name)`、`lookup(table, id)` | 返回独立数据副本；未知表或ID拒绝 |
| `room_context(room_id)` | 房间、连接、当地内容及多地交互事件 |
| `connections(room_id)` | 保留首开侧、永久旗标、门口分区等字段 |
| `physical_passage(room_id, door_id)` | 由锁定门线及两侧房间轮廓给出本端向外方向、对端房号和地图门段。室内正面门另读 `entrances` |
| `condition_match(row, flags, equipped)` | 已知条件的满足情况、缺失与排除项；未知条件拒绝 |
| `dialogues_for(room, flags, equipped, zone)` | 按位置和状态选取各说话者最高优先级对白；相同优先级采用源顺序中最后匹配的一行 |
| `quest_status(id, flags)` | 步骤、发现、接受、完成和下一步；普通核心状态不泄露未遇见的地方任务 |
| `shop_quote(id)`、`upgrade_quote(id, target_level)` | 读取包内价格和内容哈希；调用方仍需执行资格、余额及事务检查 |
| `enemy_drop_profile(profile_id)` | 按独立档案返回物种、档位与单只金币，不依赖房间或敌群 |
| `enemy_drop(group_id, species_id)` | 规划与兼容查询，返回档案身份、所在房间、`planned_count`和单只金币；`count`为兼容别名，均不限制实际布怪，也不发放整组总额 |
| `load_bindings(path)`、`room_document(room_id)` | 验证游戏侧绑定，未施工房拒绝装载 |
| `bound_definition(section, id)` | 验证内容身份映射到已登记实机定义 |

`bundle_sha256`应进入实际宿主的内容身份，避免同一存档被不同内容版本静默解释。Catalog不提交金币、任务进度或角色状态；这些变化继续由现有事务与保存系统处理。v45 使用 `user://playable_world_v45.json` 和浏览器前缀 `gunman_rush.rebuild.world.v45.`。此档位为空时，按 v43、v42、v41、v38、v37、v34、v29 的顺序核对既有进度。主动新建的档位优先于历史槽。[继续游戏与版本恢复](../../bible/home_and_save.md)

## 实机绑定

绑定表有 `rooms`、`npcs`、`enemy_species`、`equipment_effects`、`event_triggers` 五个部分。P01–P22 各有独立的正式房间文档。F01、F08、F16、G01、G05、M01、Z01 登记为跨区接收段。Z01 从 P12 的下部观景台进入。检修台提交主轴检修事件，回 P08 后凭记录开放 d400。P09 的 d220 直接接 G01。接收段标记 `status: placeholder`，文档带 `reception: true`，地图与 HUD 显示“接收段”。d223 的开启侧由锁定地图提供，开栅后两侧共用同一持久旗标。d017 是普通门，东龛的墙面承担壁攀条件，齿轮领取另核其世界奖励条件。绑定使宿主能够装载此房间；试玩评审及发布状态见[当前开发基线](../../project/current_state.md)。

房间绑定示例：

```json
{
  "document_path": "res://rooms/world/receivers/G01.json",
  "status": "placeholder"
}
```

正式房的登记为 `status: authored`，路径为 `res://rooms/world/<ID>.json`。绑定键、文件房号和 schema 3 文档的 `room_id` 必须一致。导出只收录本次登记的房间及锁定内容包。用于验证的绑定使用 `status: integration_test`，只有显式允许测试绑定时可用。测试房不会自动成为正式地图。

田埂小虫的世界物种绑定到 `enemy.patrol`，P02 的房内实例引用该物种及其基础掉落档案。物种身份与显示名称分开。房内具体实例继续由 schema 3 数据摆放，文档的 `content_bindings.enemy_instances` 将实例ID映射为 `{species_id, drop_profile_id}`。接入桥核对实例实机定义、物种身份与掉落档案的物种一致性。该映射不引用规划敌群，不把宏观敌群锚点当成实机出生点。

掉落档案提供稳定的 `id`、`species_id`、`tier` 和 `coin_each`。规划敌群的每个敌人项通过 `drop_profile_id` 引用同一档案，其数量和总收益仍用于设计估算。房间可以使用任意已登记且绑定到正确实机定义的物种及其档案；增加新物种或新经济档位时明确增加内容定义，不从显示名称或金币数临时推断身份。实际布怪数量与估算的差异可以报告给设计者，不作为装载门槛。

生产者的持久敌人目录保留当前没有规划组引用的物种和掉落档案；删除最后一个候选组不会使已施工房间丢失其经济定义。明确删除已发布身份仍须迁移。`WorldContentRoomBridge` 在 `room_context.enemy_budget_review` 返回候选数量/金币、实际实例数量/基础金币及差值；这是静态预算，包含当地全部候选组，不模拟玩家清怪比例或装备加成。

## 已接通的游戏行为

`OrdinaryRoomSession.open_content()` 校验并装载已绑定房间。每只敌人死亡时读取其掉币档案作为基础额，再沿用现有装备金币加成、小数累积、掉落与拾取事务。候选敌群总额不会重复发放。

接入内容的房间将同一 catalog 交给 `WorldServices`。强化菜单读取内容包里的装备归属和目标等级报价，只列出本位 NPC 负责的装备。交易提交时重新检查 NPC 所在地、在场与服务条件、物品归属、下一等级和余额。旧包沿用当时登记的服务规则。没有接入世界内容的独立房继续使用原本的组件验证配置。装备效果、参数和图标仍由实际游戏实现持有。

房间顶层的 `sites` 将世界 ID 绑定到一个真实可站立的位置。每条写 `{"at":[x,y]}`，坐标取站立时身体中心。玩家在现场主动交互，`WorldContentSites` 核对房间、距离、遮挡、当前资格和存档修订，再一起提交事件、物品与收据。能力点使用事件 ID，已有剧情来源的 `wr_*` 随同一事件记录；可单独取得的收藏、装备与钱袋各有自己的来源。二次来访保留已取得能力、余额与购买记录。

NPC 使用世界 NPC ID。任务在给予者处接受、在实际调查点取到任务物品、回到给予者处交付。支线奖励保留独立领取点。商人使用世界报价，购买后进入已拥有装备，休息处可装配。工坊交付之前收集的齿轮身份后，玩家按累计交付量逐档兑奖。

Z08 的 `wr_Z08_primary` 打开当下符合条件的结局列表。选择并确认才写入 `ending:<结局ID>` 收据并展示尾声。关掉尾声可继续探索，回访后可查看已记录的结局，或完成新满足资格的结局。

保存身份包含房间文档和内容包哈希。接入房间拒绝直接恢复不同身份的非空存档，拒绝在跨房过程中混用两个内容包；失败不改写存档。旧内容存档须使用其原包，或由正式世界宿主执行明确迁移。

## 验证边界

运行 `python3 tools/check_content_channel.py`。目录检查覆盖真实导入包、任务发现、对白、条件和未绑定拒绝；经济检查覆盖统一报价、真实扣款、重复收据、余额不足和保存失败；房间检查覆盖自由组合与增减、真实击杀与拾取、读档和不兼容存档拒绝。跨端导入检查覆盖坏包、引用、幂等与锁的原子性。`python3 tools/check_ordinary_rooms.py` 继续验证普通房与现有永久装备。

数据通道通过不等于整个世界已经可玩。新房仍按[普通房间制作](../../bible/room_authoring.md)制作、接入并验证动作、跨房与恢复。
