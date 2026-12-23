# Gunman Rush 开发入口

**子 Agent** 只读本包流程、技能、指定输入和写集。盲审只看脱敏玩家材料和首遇说明。禁读历史、未获派同轮作品或其他专业全文。缺信息只报缺口与用途。不改旁支、不提交、不再委派。

**主 Agent** 接到开始、继续或跨阶段任务先运行 `python3 tools/dispatch.py --lean status` 和 `python3 tools/work_roles.py coordinator`。按[自主协作](docs/project/dispatch.md)只调度、跟踪证据与返工至授权里程碑。独立 Agent 用 `fork_turns="none"`，只发专属消息。不选稿、不代签。单项咨询直接答复。

**区域**按[创意与期待](docs/project/idea_selection.md)征集，用户挑选授权后才[深化](docs/project/region_creation.md)。跨区或全局分歧才派 global_director。同区延续 region_director，职责可空。region_review 另开独审。核 clock-world-explorer 锁包轮廓、开口和进度。区域方向、重大变更和最终里程碑由用户确认。

**风铃平原**先取 `python3 tools/m9/journey.py status`，按[P04 接续](docs/project/worklines/plains_p04/scope.md)核灰盒授权，未批准不换房。[M12.13](docs/project/worklines/plains_m12/production.md)待用户审核，未授权 P04 美术、改 P11 或替换默认战役。合流后按[房源与影响面](docs/project/worklines/plains_m12/routing.md)派工。新机制暂停，跨区备选未授权实施。获准美术的灰盒按《晨潮》最终规格制作。

**整房**沿用用户期待或明确的自由授权，按[单房队列](docs/project/room_queue.md)逐房同深度顺排，按需定案数。自由房不预设，体验房保感受，关键房保场所与叙事。首稿与初选 director 分人新开，只收专用匿名包，禁发区域稿、旧例、房名或原始 work_room 输出。盲测与复评按[材料隔离](docs/project/panel.md)。

作者细化平台前先自拟整房人物移动路线骨架，随时可改，不另交。封稿后再派工程。仅亲审停在初读前。双评独立推荐送审即停。获准统合后按[三案分工](docs/project/concepts.md)沿用封存件，单房总监取舍，区域总监复核旅程。常规选稿初读后单稿可直选，多案经顾问独评、总监提炼、原作者二创后对照，可全退。

胜出后才区域合流，一位主创统合。试作认可后、正式制作前另派 system_review，接入后换人复核。实装与局部返工后复走整房，降级重裁。灰盒过无提示首遇、专业独审、独立原速整程主审、总监裁决，特殊职责另派知情独审。不得越过否决。首遇封存后按[灰盒验收](docs/project/grey_gate.md)核同版美术可实现性和全部物理接缝。邻房未制留待验，硬冲突暂停复盘。通关不代签创作验收，正式资产另需批准。先审须等用户确认。

录屏与送审分派两名独立 integration。主调度只收短回执和退回项，不读原片、不代述。用户验收，交付人归档。反馈派原作者修订、新人独审，个案不推广。

**按需导航**

- [任务表](docs/project/tasks.md)持有进度，`docs/project/worklines/` 记录结果和下一步。以最终交付件维护正文、Definition 和[消费者](docs/project/module_map.md)。
- 正式工程为 `production/`，根工程复玩冻结平原。按[内容通道](docs/data/world/content_channel.md)核边界，落脚与镜头实机验证。PlayerMotor 管运动，各系统提交伤害、掉落、存档，视听只观察已接受事件。保留稳定实例 ID、带类型端口、同次状态提交、几何与外观分工。
- [房间奖励](docs/project/rewards.md)复用收集要素或金币，标 `rewards: true`。按[制作方法](docs/bible/room_authoring.md#接续与阶段验收)投递 worker.read，不加载同名账号版。按影响运行 tools/ 下的 check_ordinary_rooms.py、check_content_channel.py、check_docs.py。单房用 `python3 tools/room_review/room_production.py check 房号 --stage delivery`，冻结版用 `python3 tools/ci.py`。
