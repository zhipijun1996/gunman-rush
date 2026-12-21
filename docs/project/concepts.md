# M8.8 先构思整房，再分人试作

区域总监沿实际旅程选房，只定必要体验，可留空。玩法、空间和构思方法交给作者。按[比较价值](dispatch.md#先决定这段旅程的作用)决定投入。需要对照时可用本轮 **2+1**，两人用已有行为自由组合，一人主动探索原创体验，可提新交互或活用现有规则。三案共享首访事实与整房目标，不把分工变成创意配方。后续新房保留构思与工程分工，其他规模另选相应流程。[M8.7](trio.md) 仍按原协议。

[M9 逐房开发](journey.md)延续先独立构思、封存后另派工程的分工。下列命令只办三案。P19 的 02 仅获用户灰盒批准，正式接入与美术另验。

## 匿名构思

world 核锁包、来向、能力与开口。准备员在仓库根目录另开批次，如 `d=build/trial88`，`room` 取核实的房号。按[三案输入](trio.md#起稿)备齐 contract.json、public.json、climate.txt、intent.md 与 focus.txt。只用能保住真实硬条件的合同。P01、P02 走首访教学投影，均保留两项硬职责。P02 有枪、无额外能力，首访从 d001 到 d002，保留两个双向下口。内部记录选房与旅程依据，公开事实和气质不夹带旧案、评价或推荐解法。

```sh
python3 tools/work_concepts.py "$d" "$room" prepare
python3 tools/work_concepts.py "$d" "$room" verify
```

三位作者分别用 `fork_turns="none"`。各自只收自己 packets 子目录的 brief.json、flow.md、craft.md 和中性输出位置。匿名简报用自然语言给行为类别和各自权限，只补推演所需的物理事实。隐藏原案、模板、工程参数、实现接口和试跑成本。禁加范例、指定组合、往轮意见或其他人的分工。

交无署名整房构思，草图或轮廓与位置关系由作者自行表达，写清玩家的关键动作和结果。新增交互另写一句触发与结果。调度侧私存映射，按原文收齐 `drafts/a.md`、`drafts/b.md`、`drafts/c.md`。保留独立附件和版本，工具只封存这三份正文与派工依据。

```sh
python3 tools/work_concepts.py "$d" "$room" verify
python3 tools/work_concepts.py "$d" "$room" freeze
python3 tools/work_concepts.py "$d" "$room" handoff
```

## 分案试作

三稿封存且 handoff 复核通过后，另开三位工程师，一人一案，只给本案原稿、必要事实和[工程协议](../../tools/room_lab/README.md)。各用独立写集。按需接入成熟行为与组合，试通实际镜头下的关键动作、结果和恢复。尺寸可调。原作者可看本案实现，指出体验偏差，交工程复测。不能为跑通而悄悄删改玩法。无法兑现时明列差异、玩家损失和未测项，退回处理。原稿改动另开批次，保留原封存件。

## 两轮独立推荐

独立采集者随机编号，同一实现版本贯穿两轮。单房总监独立新开，只评本房。区域总监延续本区，对照旅程。两人均与创作、工程、采集分开，互不看意见。双方各轮按[三案格式](trio.md#只评两轮)交逐案原话、pick 和 why，可无偏好或全退。

- **第一轮看静图**。绝对目录 `media` 仅放 01.png、02.png、03.png，只发无字整房图。静评可另加 `probe` 对象，用候选编号作键，每案一个字符串，写想实测的具体走法和疑问。只问能从画面核对的事，不带身份、推荐或评价。
- **两轮之间补证**。双方静评均封存后、添加动态文件前运行 probes。核对问题已脱敏，仅把导出的分案问题给独立录制者。按同版实际视野录普通走法，针对疑问补录，保留失败和未覆盖项。不得向总监发对方问题、试跑报告或答复。
- **第二轮看动态**。保留原图，增加同编号三段 MP4 与 rules.json。登记后只补发实走画面与新增规则的简短触发和结果，无新增则填 `{}`。不附解说、自评或工程判断。两人各自指出哪一步让自己维持或改变推荐。补证并入这一轮，不加第三轮。

```sh
# iris、reed 换为两人的固定匿名代号。每人提交后分别封存
python3 tools/work_rounds.py "$d" prepare iris reed "$media"
python3 tools/work_rounds.py "$d" seal still room iris
python3 tools/work_rounds.py "$d" seal still region reed
python3 tools/work_rounds.py "$d" probes > "$d/probes.json"
# 采集补齐并核实同版媒体后
python3 tools/work_rounds.py "$d" motion "$media"
python3 tools/work_rounds.py "$d" seal motion room iris
python3 tools/work_rounds.py "$d" seal motion region reed
# 交付人核验并取四份原话
python3 tools/work_rounds.py "$d" verify "$media"
```

对照空间是否趋同，沿真实走法看何处真的改变了判断、动作或后果。合理重复可保留。未测直说，观看演示、抽帧或脚本模拟不能证明盲玩。工具核顺序和摘要，实际隔离、版本、播放与覆盖另核。交付人按编号并列画面、两人两轮原话、分歧和未测项，先审即停。推荐不选稿、不换房、不签收。[正式系统整合独审](dispatch.md#系统整合独审)、首遇、专业独审、整程主审和[灰盒许可](grey_gate.md)另办。

[本轮运行记录](worklines/plains_m8/p19-m88.md) · [单房队列](room_queue.md)

## 双评后的统合与对照

**用户先审，到送审即停。** 只有用户授权继续，才把同编号的四份封存原话交回两位总监。保留原评里的分歧，别改票，也不追加盲评或顾问轮。原人不可用时明确交接同一职责与授权边界，不冒用原签名。

- 单房总监在 `decision/room.md` 写一次取舍。沿具体走法看各稿哪里值得亲历、哪里会失效，其他稿的长处能否补上，借用会损失什么。可以直选、交一人二创，或全退。不借也说清理由。给主创的是想守住的经历和要解决的问题，解法由主创定。
- 区域总监在 `decision/region.md` 核对前后旅程、硬职责和未兑现的学习机会。冲突先解决，越权交用户。值得另试的落选点子可在 `decision/seed.md` 留出处和适用情境，区域侧按需取用，不投后续首稿。
- 直选和全退到此结束本次统合。二创由原作者或明确交接的一位继任主创交 `design/plan.md`，按需试借、改写或舍弃，工程另派。既有原稿原样留存。主创只收本案必要材料、委托和边界，盲测与专审各自隔离。

用原 `work_rounds.py verify` 导出的 `lab/final.json` 与原 `build/批次/` 一起归档，从独立交付记录取 ZIP 的 SHA-256。下例用 Bash，`R` 是新目录，`zip`、`sha` 指向旧归档和可信摘要，`d` 是包内原派工目录。代号、来源、用户授权和实测条件按实替换。

```bash
synth=(python3 tools/work_synthesis.py "$R" "$zip" "$sha" --base "$d")
# 两位总监的交接定稿后，二创可只留一个来源。继任时把 --author 换为 --successor
"${synth[@]}" handoff rework --authorization "$grant" --sources 02 03 --author maker
# 或用 handoff direct --authorization "$grant" --sources 02
# 或用 handoff reject --authorization "$grant"
# 仅二创在新版复核齐备后对照。无补片时省略 --extra
"${synth[@]}" compare 04 --conditions "$conditions" --first fern --gameplay lake --extra west.mp4
"${synth[@]}" verify
```

**改版重新取证。** 在 `final/` 存来源原案与新版各自的编号 PNG 和原速 MP4。原片缺失就按原实现同条件重录，标明重录、版本和差异。按相同来向、能力、进度与视野，比较普通走法、最快绕过、主动争取、失手恢复与适用回访。新开无提示首遇，再由独立玩法专审复核，分别交 `qa/first.md`、`qa/gameplay.md`，注明当版、观察方式与反证。两位总监据此在 `decision/room-final.md` 和 `decision/region-final.md` 说明实际增益、损失、旅程影响和未测项，可留原案、选新版、退修或全退。未验证不通过，不能越过独审否决。[灰盒验收](grey_gate.md)与用户许可另办。

工具从旧包核派工、静动登记、四份原话及封签和原汇总，**不重验历史媒体**。新目录的 `decision/handoff.json`、`decision/comparison.json` 只索引交接和当次证据。另存命令返回的摘要，复核时与 `verify` 输出比对。人员、授权、同条件、实际播放和结论由人核实。核对成功不签收，改版另开目录。
