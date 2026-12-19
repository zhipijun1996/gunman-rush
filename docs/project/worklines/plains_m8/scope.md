# 风铃平原 · M8.4R 区域送审

[手机审看](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8r/) · [实形地图](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8r/#map) · [沿途推演](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8r/#journey) · [表现语言](https://plains-fieldbook.zhipijun1996.chatgpt.site/m8r/#style) · [区域总监取舍](revision.md)

**停在用户审核。** 仅交区域提案，没有单房开工、物种定型、P11 返工或正式地图变更。世界沿用 V45。本次为 22 间房、23 处内接缝、7 处区外接口提出 13 段走法。路线表示可供检验的条件与顺序。房内可达性、区外来向与实机体验待验。

## 日常恢复

按[分工与匿名派工](../../dispatch.md)操作。调度只取状态。同区由原区域总监接续，换人时只交版本、已确认方向和当前问题。房型供总监看相邻节奏，职责可留空。七处空白保持开放。硬职责、世界事实与已有承诺分别核对。美术共用《晨潮》的光色、边缘与动作辨识原则，具体物种、物件与画面在单房创作中探索。已有内容的证据只在涉及它时对照。

```sh
python3 tools/m8/region.py status
python3 tools/m8/region.py packet region_director
python3 tools/m8/region.py packet region_director --room P11
python3 tools/m8/pulse.py --room P11
```

- [区域方向](../../../../tools/m8/data/direction.json)、[短职责](../../../../tools/m8/data/rooms.json)和[承诺](../../../../tools/m8/data/record.json)组成送审版。改版前另存三份与 inventory.json，用 `python3 tools/m8/region.py impact 旧目录` 找受影响的房、邻接和旅程。变动只复审相关部分。
- 区域总监单独维护 [ledger.json](../../../../tools/m8/data/ledger.json)。合流、实走或反馈改变判断时，保留实况、阶段、证据摘要和待核问题。pulse 按房查邻接与相关路线，证据变更只显示待复核。同类相邻只提示比较，允许有意重复。实况与提案分开更新，不随派工下发。生物、机关、环境和美术按需查[现况](inventory.md)。提案和库存都不作为首稿配方。
- [旧候选归档](candidates-84.zip)只用于明确指派的历史追溯。旧版草案与复核另存 studio.zip、review.zip。禁止将档案、旧消息、知识索引、房型表或前作直接交给创作者和初选总监。局部线索只在胜出后按需提取。重大变更另请用户决定。

## 实际派工

1. 首稿每人新会话。以锁包核实匿名硬条件，保留身份气质和动作尺度。按工作量选择人数，开放四案可用两常规两探索或自拟[可选问题](../../../../tools/m8/questions.json)。平原旧委托的邻接节奏不下发。
2. 单房总监再新开。先给共同空间、动作、来向与匿名图文轮廓。封存逐案初读，再向同一人揭示原目标口、通行条件含义、硬职责和玩法。两次均从当阶段生成新目录，见 [work_isolate 指令](../../dispatch.md#整房与美术)。缺事实按用途补，作者身份与其他轮次继续隔离。
3. 选定后才按已授权范围合流。本版未确认，单房接收暂停状态。正式队列核验 selection 与同房依据。已有正式内容的工程维护限绑定房源。区域独审另开，先按事实独立推演，再揭示同版区域资料。普通盲审没有揭示步骤。共享目录中的行为仍依赖收件人遵守读集。

## 核验与证据

[实投样本与独审记录](isolation-84r.zip)含三组收件材料、初读与揭示回执、发现问题的前两次收件记录、区域和系统独审、页面验证记录。解压后可用 `sha256sum -c sha256.txt` 核对。首稿采用开放房，初选采用有明确职责的小镇。四幅无序几何图只测编号对应、隔离和信息恢复，并非关卡初稿。首稿实收目录与存档逐字节相同。两阶段实收包来自 focus，正式 --director 导出与其按图文去除随机编号后相同。探针不会创建正式授权。

```sh
python3 tools/m8/region.py check
python3 tools/m8/isolation.py
PYTHONPATH=tests:tools python3 -m unittest test_m8_isolation test_m8_region test_dispatch_cli
python3 tools/m8/audit_inventory.py
python3 tools/m8/build.py /dev/shm/m84r/book
python3 tools/m8/verify.py /dev/shm/m84r/book
```

库存核验需已导入资源。手机站源码 `28fd14f11c4ba6b418456773f9f0cb3eeed2da15`，新路径 /m8r/。验证范围为静态检查及 Node 模拟交互，未测手机真机。区域复核特别留意先持壁攀再到达、逆向首次进入 P11 和跨区先入镇的情形，不能默认玩家走过正向路线。

送审摘要 `5ea9b8690e638c3450b802c4ad1e18320e94d5112d5731ae29bd2d79fde38870`。decision 为空。收到整版确认时才记录 by 为用户、scope 为区域方向、source 为本目录 decisions 下的原话记录路径、quote 为逐字原话、sha256 为本版摘要。原件含会话出处、日期、完整摘要与 用户原话「逐字摘录」。部分确认单记，正文与依据变更保留旧决定并复核。调度核实原话及授权范围，方向确认不自动开工。
