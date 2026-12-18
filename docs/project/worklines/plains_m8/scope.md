# 风铃平原 · 区域规划 M8.0–M8.4

[手机审看](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8/) · [实形与房型](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8/#map) · [沿路推演](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8/#journey) · [待定取舍](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8/#decisions)

**等待用户审核本版。** 授权仅到区域方案。保留 V45 世界和现有成品。未启动美术基准制作、物种试作、P11 返工、其他单房或存档改动。P11 仅灰盒体验获认可，当前美术只作对照。区域方向确认后仍应单独核实下一阶段授权。

## 恢复与分工

主调度按[总监分工](../../dispatch.md#总监分工与区域独审)派工。延续本区总监，超过上下文或无法恢复时只交本版摘要、用户原话、待验证点和本次必要的材料。区域总监维护本区体验线与房型，单房总监负责当房匿名取舍，跨区分歧才交全局总监。生物、机关和美术由原专业按需深入。单房主创与独审都不能自行把一次成功推广到全区。

```sh
python3 tools/m8/region.py status
python3 tools/m8/region.py packet region_director
python3 tools/m8/region.py packet region_director --room P11
python3 tools/m8/region.py packet director --room P11
```

### 区域资料如何用

- [记录](../../../../tools/m8/data/record.json)保留已实装的局部体验、来源和未决问题。[区域方向](../../../../tools/m8/data/direction.json)保存核心体验、探索旅程与沿途重遇。[逐房账本](../../../../tools/m8/data/rooms.json)给出主类型、此处存在的理由、玩法、玩家视角下的画面、回程与可推翻之处。主类型用于调节邻房节奏，和[首稿职责](../../../../tools/m69/data/rooms.json)的开放程度是两件事。房间不按面积自动定型。
- [盘点](../../../../tools/m8/data/inventory.json)按[核对范围](inventory.md)区分基准、正式使用、库内储备和试作。房卡的 seeds 是可考虑的候选，不能据此推断该房已经放置。优先找最适合体验的解法，允许复用、衍生、另创或删去。新物种要能讲清它的活动、可碰部位、受击、脱离玩家后的去处以及回访；机关要看起因、动作、结果与回程状态。只在方案选定后核对，探索期不给任务清单。
- 全局事实沿用[知识索引](../../knowledge/README.md)和[美术基准](../../../bible/dawn_style.md)。几何与进度来自 V45 锁包。全区构思共用[委托](commission.md)与 `python3 tools/m8/facts.py`。这是整区材料，不可发往房间首稿。地图尺寸是外接框，实际形状看实形图，门段连通不等于房内可达。
- 跨房的匿名作者、首遇和实机独审不拿区域包。普通房先走原流程。适合开放四案的房间可沿用两常规两探索，或采用 [可换的四个问题](../../../../tools/m8/questions.json) 作为 work_lenses.py 的 --questions 输入。一次只发一个私包。可留空，换到无关房时重写。禁止直接发房型表、旧布局、物种清单或四份提示。候选胜出后才交给当房总监作对照，保留改写与全退的空间。
- `packet` 先核本版。主调度只取状态，区域总监取概要，再按房取邻接、已有承诺和建议。独审在自己推演之后才看同版材料。用户未确认期间，单房总监和各专业只得到暂停状态。确认后也只按单房和专业取所需字段，不能将提案当成指令。工具控制发出的内容，共享目录权限仍由角色遵守。

## 更新与验收

改动前先将 tools/m8/data 四份 JSON 存为独立快照。保留用户决定原文和旧版本，替换数据后用 `python3 tools/m8/region.py impact 快照目录` 查直接改动、涉及同一元素的房、相邻接口与经过的路线。优先复核有影响的来向、状态和连续体验，未改动的技能或整套素材不重跑。更新当房已有依据时让区域总监明确哪些经验可以迁移，重大改变回到用户审核。

本版 decision 为空。收到用户明确决定后，交付人记录原话、来源与版本。仅在确认整版方向时，将 record.json 的 decision 设为含 by（用户）、scope（区域方向）、source（docs/project/worklines/plains_m8/decisions/ 下的决定文件，内含完整摘要和「用户原话」标记，格式见下）、quote（对应用户原话）与 sha256（本版 status 输出）的对象。文件以 用户原话「逐字摘录」 记录对应消息，另附会话出处与可核对的日期。部分确认分开记，不替整版签收。工具只核文字与版本一致，授权真实性仍由调度核对。正文或基准变更后保留旧回执，新版重新待审。

```sh
python3 tools/m8/region.py check
python3 tools/m8/audit_inventory.py
python3 tools/m8/build.py /dev/shm/m8/book
```

重建时使用锁定 Godot 和已导入的正式资源。手机站保留原审看页及其相邻路径，发布目录为 /m8/。地图与路线是静态设计推演，不能作为实机可达、性能、首遇或最终品质的证明。

## 从四份区域初稿到本版

[匿名初稿与比较依据](studio.zip)保存四份原稿、当时实际投递的区域事实、两位顾问的独立比较与区域总监初读，也保留两项复核的独立推演。提供旧版的目的只为追溯。后续派工按需发新版摘要，不能拿原稿包给单房作者。初稿中 P08 的兑换项曾列为空能力条件，仍须另查交付要求，不能当成免费拾取。新版 facts.py 已将兑换与商店条目留给专项。

接入普通任务板时区域总监可用 `"role":"region_director","region":"P","m8":true` 绑定本版摘要与指纹。单房胜出后按需给 `"role":"director","room":"P11","m8":true`。绑定材料的任务交新草案，交接人再独立更新正式账本，避免任务自行改写所依赖的输入。不要把初读与揭示合并为同一包。过时的 P06 画风未定交接已从现行知识退役。

## 送审版及验证边界

[区域总监的取舍与后续验证问题](direction.md) · [独审、返工对照与手机页核验](review.zip)

送审版 `c433d678ebbefe2942aef03ca5a6f03d2d066106b6b11f82f15929e2a56bc2a9`。在 `review.zip` 的 before 目录保留初审版，可用 impact 复查。改版另开 reviewer，覆盖 13 条行程、22 间房、23 处内接缝和 7 处区外接口。对外只确认到边界，区外纵深另验。修正 P03 东台与 P13 间的无锁往返，以及 P07 清场与领取后的区别。P11 尚需比较未见过甲虫与熟悉甲虫的两组首次瞄准、接触预期和离场理解。

手机站源码版本 `d02d6319866d4717bbfaccc4e268356f4c6e450c`。静态审看页复用同站 /herd-dawn/panorama.png 作 P11 候选示例。已校对 SVG 原始坐标、门段与链接，Node 在模拟页面元素上验证了房号跳转、类型与旅程联动、复位和资产深链。未测试浏览器实际布局、触控手感或真机运行。

```sh
python3 tools/m8/verify.py /dev/shm/m8/book
PYTHONPATH=tests:tools python3 -m unittest test_m8_region test_bells_knowledge test_dispatch test_dispatch_cli test_work_feedback test_work_knowledge test_work_roles.RoutingTest
```

独立运行旧工程 test_region_creative_direction 时有 5 项报错。使用改动前提交 `53487eb8b` 的源码与相关输入复现相同五项。三项来自旧区域登记与当前圣经文件摘要不符，两项缺少根工程 shaders/windkeeper_pressure_foreground.gdshader。没有替换旧用户批准记录或补造历史资源。M8 使用当前正式工程的锁包与用户选定的《晨潮》基准。
