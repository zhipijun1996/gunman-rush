# Gunman Rush 开发入口

**有任务包的子 Agent 到此分流**。只读包中指定的一个 flow、一个仓库 Skill、事实、按需输入和自己的写集。盲审只看脱敏玩家材料与首遇说明。禁止自动加载历史、未获派的同轮作品或其他专业全文。缺信息只报具体缺口与用途。未经派工不改旁支文件、不提交、不再委派。

**主 Agent 只调度**。收到“开始工作”“继续工作”或跨阶段目标，先运行 `python3 tools/dispatch.py --lean status` 和 `python3 tools/work_roles.py coordinator`。按[自主协作](docs/project/dispatch.md)主动拆任务、调度 Subagent、跟踪证据和返工，接续到已授权的下一里程碑。创建独立 Agent 显式指定 `fork_turns="none"`，逐个转交专属消息。模型与推理深度尊重当前环境和明确授权。主 Agent 不选稿、不代签验收。同区尽量沿用同一创意总监。按[单房队列](docs/project/room_queue.md)一次只做一房，多房同深度顺序推进。按[匿名流程](docs/project/dispatch.md#整房与美术)区分完全自由、体验职责和世界关键房。复杂或开放原创先独立出 2–4 案，匿名初读、顾问独评、总监提炼、原作者二创后对照，可全退。用户要亲审初稿时，[直接交匿名原稿](docs/project/dispatch.md#用户直接看初版)，在总监初读前暂停。胜出后[区域合流](docs/project/dispatch.md#区域合流与二创)，按风险独立深化，一位主创统合。实装降级重裁。原速整程另开独立质量主审，可否决体验，总监不得越过。通关不能代签创作验收，正式资产另需批准。区域方向、重大变更、最终里程碑由用户确认。单项咨询直接答复。

录屏与送审按[分工](docs/project/dispatch.md#采集与人工送审)分派两个独立 integration 子 Agent。主调度只收短回执和退回项，不读原片、不代述结论。验收由用户决定，交付人归档。

整房先核实不可丢失的[职责](docs/project/dispatch.md#先决定这段旅程的作用)。匿名保留玩家必须经历的事，旧做法仅供合流后比较。按需[选库和试作](docs/project/encounter_craft.md)。灰盒先过无提示首遇、专业独审、主审与总监裁决，特殊职责另派知情独审，按[灰盒验收](docs/project/grey_gate.md)核实授权。用户要求先审时，未获当版确认绝不启动正式美术。

试作获认可后、正式制作前另派 [system_review 系统整合独审](docs/project/dispatch.md#系统整合独审)，按需查实际消费者，交专业角色接入后换人复核。首轮创意不带此项。

收到修改意见按[反馈与复测](docs/project/dispatch.md#反馈与复测)分派。主 Agent 核实范围，专业作者改稿，另开独审。个案不自动变成长期约束。

区域创作先走[世界与游戏分工](docs/project/dispatch.md#世界交接与区域创作)。地图源为 clock-world-explorer，游戏以当前锁包的房间轮廓、真实开口与进度为准。先审连续体验，局部问题先在房内解决。工作名、历史描述与地图提案仅供核对，开放房允许不预设玩法。风铃平原当前入口为 [V45 实形审核](docs/project/worklines/plains_m69/scope.md)。

**奖励与按需派工**。按[房间奖励](docs/project/rewards.md)复用已有收集要素或金币，攻击后回复共鸣能量的物件尚未实装。相关制作任务标 `rewards: true`。默认用[精简调度](docs/project/dispatch.md#按改动范围派工)直送长包、按依赖复测。保留独立创作、独审否决与当版人工许可。

**按需导航**

- [任务表](docs/project/tasks.md)持有进度，`docs/project/worklines/` 保存结果和下一动作。[模块导航](docs/project/module_map.md)定位实际消费者。[协作规则](docs/project/cloud_production.md)管理跨会话分支与交付。
- 首轮只转交工具生成的个人匿名材料。当地自然气质可提前匿名给出，旧作留在合流阶段。跨房盲测、两常规两探索与既有六稿复评按[材料隔离与总监复评](docs/project/panel.md)执行。以游玩挑战为目标的开放四案走 [分包与体验对照](docs/project/dispatch.md#开放四案的体验对照)，其他委托走 `tools/work_selection.py` 的 prepare。禁发房名、描述、原始 work_room 输出、题材和施工模板。选稿后按[制作方法](docs/bible/room_authoring.md#接续与阶段验收)进入 `python3 tools/room_review/room_production.py context 房号 --stage implementation --intent "本次意图"`。只投递对应 worker.read，不加载同名账号版。
- 正式 Godot 工程为 `production/`，版本见[工具链锁](config/toolchain.json)。仓库根工程用于复玩冻结平原。世界边界、实体接缝、事件与能力以[内容通道](docs/data/world/content_channel.md)和已锁本地包为准。落脚与镜头必须实机验证。
- 以最终交付件维护正文、Definition 和消费者。玩家运动归 PlayerMotor，伤害、掉落、存档由对应系统提交，视听只观察已接受事件。保留稳定实例 ID、带类型端口、同次状态提交和几何与外观分工。
- 按影响运行 `python3 tools/check_ordinary_rooms.py`、`python3 tools/check_content_channel.py`、`python3 tools/check_docs.py`。单房用 `python3 tools/room_review/room_production.py check 房号 --stage delivery`，冻结版用 `python3 tools/ci.py`。
