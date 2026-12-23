# Gunman Rush 开发入口

**子 Agent** 仅读任务包内的流程、技能、指定输入和自己的写集。盲审只看脱敏玩家材料与首遇说明。禁加载历史、未获派的同轮作品或其他专业全文。缺信息只报具体缺口与用途。未经派工不改旁支文件、不提交、不再委派。

**主 Agent 只调度**。“开始工作”“继续工作”或跨阶段目标先运行 `python3 tools/dispatch.py --lean status` 和 `python3 tools/work_roles.py coordinator`。按[自主协作](docs/project/dispatch.md)拆分、派发、跟踪证据与返工，接续到授权里程碑。独立 Agent 用 `fork_turns="none"`，只发专属消息。不选稿、不代签。单项咨询直接答复。

**区域创作**先按[创意与房间期待](docs/project/idea_selection.md)征集，用户挑选后才按授权[深化](docs/project/region_creation.md)，再按[总监分工](docs/project/dispatch.md#总监分工与区域独审)。跨区或全局分歧才派 global_director。同区延续 region_director，职责可空。region_review 另开独审。核实 clock-world-explorer 锁包轮廓、开口与进度。风铃平原先取 `python3 tools/m9/journey.py status`，按[M9 旅程](docs/project/journey.md)和[P04 接续](docs/project/worklines/plains_p04/scope.md)核授权。P04 动态灰盒已接入八房试玩，内部验收通过，待用户审核。未获批准前停在当前房。M9.1 规划、P01、P02 西下修订与 P03 灰盒已通过。M12.8 已通过。[M12.13](docs/project/worklines/plains_m12/production.md) 七房统一入口、两处接缝和五房《晨潮》美术待用户审核。未授权 P04 美术、改 P11 或替换默认战役。合流后按[房源与影响面](docs/project/worklines/plains_m12/routing.md)派工。[M11.3S 已记录](docs/project/worklines/plains_m11/third/scope.md)，暂停创作新机制。保留铃禾、兜粉虫、蒲公英借伞、气流与风源和新版惊跳蚱蜢。六项跨区域备选仅供按需查阅，未授权实施。P05 的 01、P19 的 02 灰盒已通过，获准美术的灰盒直接按《晨潮》最终规格制作。既有版本见 [M8](docs/project/worklines/plains_m8/scope.md)。新房先独立构思，封稿后再分派工程，按需选案数。[三案分工](docs/project/concepts.md)仅按当轮授权。区域方向、重大变更和最终里程碑由用户确认。

**整房**先核用户期待或明确的自由授权，已有原话直接沿用。按[单房队列](docs/project/room_queue.md)逐房同深度顺排。按[匿名流程](docs/project/dispatch.md#整房与美术)核职责与案数。自由房不预设，体验房保感受，关键房保场所与叙事。首稿与初选 director 分人新开，只收专用匿名包，禁发区域稿、旧例、房名或原始 work_room 输出。盲测与复评按[材料隔离](docs/project/panel.md)。仅亲审停在初读前。双评独立推荐送审即停。获准统合后沿用两轮封存件，按[三案分工](docs/project/concepts.md)由单房总监提炼取舍、区域总监复核旅程，按需二创和同条件对照。

常规选稿初读后单稿可直选，多案经顾问独评、总监提炼、原作者二创后对照，可全退。胜出后才[区域合流](docs/project/dispatch.md#区域合流与二创)，按需[选库试作](docs/project/encounter_craft.md)，一位主创统合。实装降级重裁。试作认可后、正式制作前另派 [system_review](docs/project/dispatch.md#系统整合独审)，接入后换人复核。灰盒过无提示首遇、专业独审、独立原速整程主审、总监裁决，特殊职责另派知情独审。不得越过否决。首遇封存后按[灰盒验收](docs/project/grey_gate.md)核同版美术可实现性和全部物理接缝。邻房未制留待验，硬冲突暂停复盘。通关不能代签创作验收，正式资产另需批准。先审时须等用户确认。

录屏和送审按[分工](docs/project/dispatch.md#采集与人工送审)派两名独立 integration。主调度只收短回执与退回项，不读原片、不代述。用户验收，交付人归档。反馈派原作者修订、新人独审，个案不推广。

**按需导航**

- [任务表](docs/project/tasks.md)持有进度，`docs/project/worklines/` 记录结果与下一步。按[协作规则](docs/project/cloud_production.md)交付。以最终交付件维护正文、Definition 和[消费者](docs/project/module_map.md)。
- 正式工程为 `production/`，根工程复玩冻结平原。[内容通道](docs/data/world/content_channel.md)核世界与系统边界，落脚与镜头须实机验证。PlayerMotor 管运动，各系统提交伤害、掉落、存档，视听只观察已接受事件。保留稳定实例 ID、带类型端口、同次状态提交、几何与外观分工。
- [房间奖励](docs/project/rewards.md)复用收集要素或金币，攻击回复共鸣物件尚未实装。相关任务标 `rewards: true`。按[制作方法](docs/bible/room_authoring.md#接续与阶段验收)投递 worker.read，不加载同名账号版。按影响运行 tools/ 下的 check_ordinary_rooms.py、check_content_channel.py、check_docs.py。单房用 `python3 tools/room_review/room_production.py check 房号 --stage delivery`，冻结版用 `python3 tools/ci.py`。
