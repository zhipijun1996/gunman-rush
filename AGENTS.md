# Gunman Rush

游戏技能只用仓库 `.agents/skills/`，禁用账号版。

**子 Agent** 只读包内流程、技能、输入和写集。盲审只看脱敏玩家材料和首遇说明。禁读历史、未获派同轮作品或其他专业全文。缺信息只报缺口与用途。不改旁支、不提交、不再委派。

**主 Agent** 开始、继续或跨阶段先跑 `python3 tools/dispatch.py --lean status` 和 `python3 tools/work_roles.py coordinator`。按[自主协作](docs/project/dispatch.md)只调度、追踪证据与返工至授权节点。独立派工用 `fork_turns="none"`，只发专属消息。不选稿、不代签。单项咨询直接答复。

**区域**按[创意与期待](docs/project/idea_selection.md)征集，用户选定授权才[深化](docs/project/region_creation.md)。跨区或全局分歧才派 global_director。同区沿用 region_director，职责可空。region_review 另开独审。核 clock-world-explorer 锁包轮廓、开口和进度。区域方向、重大变更和最终里程碑由用户确认。

**风铃平原**先取 `python3 tools/m9/journey.py status`。灰盒通过 [P04](docs/project/worklines/plains_p04/scope.md)、[P11 v2](docs/project/worklines/plains_p11/scope.md)（西口接 P10）。[P10](docs/project/worklines/plains_p10/scope.md) 动态灰盒通过。[P21 与 P18](docs/project/worklines/plains_tide/scope.md)第二版灰盒通过。[P09](docs/project/worklines/plains_harbor/scope.md)灰盒通过。[回程三房](docs/project/worklines/plains_return/scope.md)灰盒已通过。统一试玩已接 22 间，P22 沿用原生牧风者。[全区正式美术](docs/project/worklines/plains_dawn/scope.md)已接入 22 间，用户审核通过。[P16/17/20](docs/project/worklines/plains_rewards/scope.md)灰盒、美术通过。[M12.13](docs/project/worklines/plains_m12/production.md)待审，禁换默认战役。合流后按[房源](docs/project/worklines/plains_m12/routing.md)派工。暂停新机制，跨区备选未授权。

**整房**依用户期待或明确自由授权，按[单房队列](docs/project/room_queue.md)逐房同深度顺排，按需定案数。自由房不预设，体验房保感受，关键房保场所与叙事。首稿与初选 director 分人新开，只收专用匿名包，禁发区域稿、旧例、房名或原始 work_room 输出。盲测与复评按[材料隔离](docs/project/panel.md)。

细化平台前同步推敲整房移动路线骨架与场景结构，可改，不另交。封稿后另派工程。仅亲审停在初读前，双评送审即停。获准统合按[三案](docs/project/concepts.md)沿用封存件，单房总监兼看造型与动作，区域总监核旅程。常规初读后单稿可直选，多案经顾问独评、总监提炼、原作者二创后对照，可全退。

胜出才合流，施工前独立空间顾问提重组建议，主创回应并统合。试作认可后、正式制作前派 system_review，接入后换人复核。实装、返工后复走整房，降级重裁。[灰盒](docs/project/grey_gate.md)过无提示首遇、专业独审、独立原速整程主审、总监裁决，特殊职责另派知情独审。美术可因整图或局部造型失效独立退回。不得越过否决。另核同版美术可行性和物理接缝，邻房未制待验，硬冲突暂停复盘。正式资产另需批准，须用户确认。

录屏、送审分派两名独立 integration。调度只收短回执和退回项，不读原片、不代述。用户验收，交付人归档。反馈派原作者修订、新人独审，个案不推广。

**导航**

- [任务表](docs/project/tasks.md)记进度，`docs/project/worklines/` 记录结果和下一步。以最终交付件维护正文、Definition 和[消费者](docs/project/module_map.md)。
- 正式工程 `production/`，根工程复玩冻结平原。按[内容通道](docs/data/world/content_channel.md)核边界，落脚与镜头实机验证。PlayerMotor 管运动，各系统提交伤害、掉落、存档，视听只观察已接受事件。保留稳定实例 ID、带类型端口、同次状态提交、几何与外观分工。
- [房间奖励](docs/project/rewards.md)复用收集要素或金币，标 `rewards: true`。按[制作方法](docs/bible/room_authoring.md#接续与阶段验收)投递 worker.read。按需跑 tools/ check_ordinary_rooms.py、check_content_channel.py、check_docs.py。单房用 `python3 tools/room_review/room_production.py check 房号 --stage delivery`，冻结版用 `python3 tools/ci.py`。
