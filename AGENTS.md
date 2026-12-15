# Gunman Rush 开发入口

V46 接续先读[当前地基与实测边界](docs/project/worklines/v46/foundation.md)。V46 的开发基线是 `v46/develop`，V45 归档与主线保持独立。跨房设计先运行 `python3 tools/v46.py check`、`python3 tools/v46.py room 房号` 和 `python3 tools/v46.py journey`。区分地图规划、已有房源、实机证据和设计假设。

重做游戏的工程根目录是 `production/`。这里使用[工具链锁](config/toolchain.json)指定的 Godot 4.7.2 gunman_sd1，所有 `res://` 路径都相对这个目录。按 F5 运行 [标题场景](production/game/application/world_shell.tscn)，选择「新游戏」从 P01 开始。仓库顶层的 Godot 工程用于复玩冻结平原。两个工程有各自的资源扫描范围和用户数据目录。

1. 读[当前状态](docs/project/current_state.md)、[任务表](docs/project/tasks.md)对应行及其 `docs/project/worklines/` 交接。
2. 逐房从 `python3 tools/room_review/room_production.py context 房号 --stage design --intent "本次意图"` 进入。按[统一制作方法](docs/bible/room_authoring.md#接续与阶段验收)加载返回的仓库内 skill，具体版本以打印的路径和哈希为准。同名账号安装版不用于本项目阶段路由。首遇试玩由制作方另启任务，只给玩家可知信息及[独立审核 skill](.agents/skills/godot-room-playtest-review/SKILL.md)。
3. 按[模块导航](docs/project/module_map.md)修改真正消费内容的代码和资源。玩家运动归 PlayerMotor，伤害、掉落和存档由对应系统提交，特效只观察已接受事件。
4. 在仓库根目录运行 `python3 tools/check_ordinary_rooms.py`。它也检查逐房交付门槛和对象覆盖。用 `python3 tools/room_review/room_production.py check 房号 --stage 阶段` 检查待接受的单房阶段，整房交付用 `--stage delivery`。冻结试玩的检查单独运行 `python3 tools/ci.py`。文档链接运行 `python3 tools/check_docs.py`。

世界设计输入来自[内容通道](docs/data/world/content_channel.md)。v45 的横纵比例均为 500 世界单位／地图单位。改版时重新读取 construction_scale，并按原角色、相机和机关的实际尺度重排路线。以房间 construction 的 bounds_world、opening_world 锁定实体边界与接缝，落脚和镜头按实机设计。在[游戏版本锁](production/config/imported_world/current.lock.json)对应的内容包内取房号、区块、来向、能力条件和事件。按[运行绑定](production/config/imported_world/bindings.json)定位实机关卡。历史门侧接收段和测试夹具仅覆盖各自的验证路径。用 `python3 tools/content_channel/sync.py --check` 检查网页更新，再显式导入版本；游戏读取已锁定的本地包。房间 schema 3 持有实际地形、怪物组合、数量和位置，网页敌群只作规划预算。修改接入、绑定或掉落消费者后运行 `python3 tools/check_content_channel.py`。

## 设计与交付

以最终交付件维护正文、Definition 与消费者。同一数字只在实际配置里定义；行为说明写触发、可见结果、反制、恢复和状态归属。修改机关时同步其独立定义、行为合同、对象页和适用验证。任务进度由任务表持有，工作线保存结果与下一步。

保留实际控制器验证、几何与外观分工、稳定实例 ID、带类型端口、同次状态提交和事件驱动视听。旧世界输入、逐房指标、工作台评分、实验场景与旧排期随平原归档。历史材料只在复现冻结版时加载。跨会话分支和发布操作见[协作规则](docs/project/cloud_production.md)。
