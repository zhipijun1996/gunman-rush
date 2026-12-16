# 自主协作 V1.2

## 收到“开始工作”

主 Agent 负责拆分、派发、验收手续、依赖和对外交付。创意总监负责同一区域的体验和选稿。独立观察者记录第一反应，专业审核者给出通过范围或可复现的问题。用户确认区域方向、重大变更和最终里程碑。普通选稿与打磨按用户实际授予的房间范围执行，不补造授权。未覆盖的工作先做可逆试验。

1. 运行 `python3 tools/dispatch.py status`。按用户点名的目标、对应的未结工作线、[任务表](tasks.md)中依赖已满足的进行中或就绪项目依次匹配。同级取表中首项。多队列用 `-b` 明确指定。无队列就由调度者从目标生成计划，不让用户自己拆。无已授权目标时只报具体决策缺口。
2. 先写本轮要证明的一个结论，再反推最小可验证交付件。凡需换专业、需先验证假设、会争写同一文件、无法一次独审或超出角色预算，继续拆分。探索结论未知就只排到下一次取舍，后续再加。能并行且写集互斥的任务一起开，满员分批。共享文件留给一个整合者。正式内容与试验分离。
3. 回收结果后核版本与范围，优先放行已满足依赖的工作，再处理退回项。循环到目标通过、到达用户保留的决定或没有可推进项。中断时保存[交接](templates/cloud_workline.md)。新会话重新核对分支、在途人员和证据，丢失的在途工作按 reset 回收。队列 CLI 只生成消息和记录状态，实际派工由当前 Codex 会话调用工具，离开会话不会后台自行工作。

## 上下文与人选

- 执行 `python3 tools/work_roles.py 角色 --skill 技能名`。省略技能名取该角色首项。[角色表](roles.json)为唯一映射，每包一个 flow 和一个仓库 Skill。预算是整个任务相关上下文的目标区间，工具对入口按 UTF-8 字节数除三粗估。超量先去历史与重复资料，再拆任务，保留硬约束。缺资料只请求“缺什么，影响什么”，补入批准的最小事实后重发。
- 新任务用 `spawn_agent` 的 task_name、message 和 `fork_turns="none"`。不复制完整对话、队列、其他人的自评、原始日志。回执号放在消息里，不另传给工具。每次构思、首遇、独审均另开。总监在同区用 followup_task 延续，转区、不可用、上下文过长时仅交接区域承诺、近期体验、未兑现线索、待决取舍与用户授权。总监不兼任独审。
- 默认沿用当前模型与推理设置。用户指定差异化配置时先查本次可用模型和深度，只有独立新会话才设置相应字段。不可用时说明实际采用值。记录真实配置，不宣称同模型多份草图代表多个模型。工具或权限缺失时继续可做项，不把主 Agent 自评签成独立审查。
- [知识索引](knowledge/README.md)按角色、阶段和区域返回摘要。首轮只投放游戏身份与必要事实，合流时才给相关专业明确认可的参考及其适用范围。盲审不拿知识。索引只用于找依据。经验先候选再复核，不把一次成功变成每间房的配方。共享工作区的阅读隔离依赖消息与角色遵守，非文件系统沙箱。发现误读、提前揭示或作者信息泄露，废弃该轮受污染的独审并换人。

## 整房与美术

**第一轮只有匿名事实。** 总监在内部确认进程和来向，调度只拿房号、首访出入口、额外能力和已知经历代号生成消息。禁止转交原始 work_room 输出、房名、题材描述、区域或机关名、原有解法、示例稿和额外的自由文本。命名、环境叙事、坐标施工与对照参考留到选定后。以下演示一次普通四案派工。

```bash
mkdir -p build/r1
printf '%s\n' '{"entry":"d005","goal":"d006","abilities":[],"history":["recoil","patrol","optional"],"stage":"早期"}' >build/r1/contract.json
python3 tools/work_selection.py build/r1/jobs prepare P06 build/r1/contract.json
# 分发四份消息且分别收稿后执行
python3 tools/work_selection.py build/r1/group freeze_concepts P06 build/r1/a.md build/r1/b.md build/r1/c.md build/r1/d.md
python3 tools/work_selection.py build/r1/group observe '01 先登高，能否折返？02 会绕进侧室，出口通哪？03 想靠窗看对岸，岔口还能看见吗？04 先走下层，上层能回来吗？'
```

- entry、goal 是真实接口 ID，abilities 只列首访已持有的 W/H/D/Q。可选 stage 为早期、中期、后期，history 可从 recoil、timing、patrol、optional、shortcut、return 中选已确认的接触经历。不推定玩家一定学会。派工前检查首访出入口和区间方向、所需能力及本房可得能力。匿名剧情条件是否满足仍由总监核对。室内门的 entry_reference_world 只作参考，不能当成已验证出生点。新的动作和系统联动需单列假设。无法表达的硬条件由调度先补匿名投影与测试，不能把原档塞给作者。
- prepare 只接受上述结构化字段。旧版 brief.txt、directions.json 入口已移除。四份消息唯一差异是自由、探索、系统、动作四个切入点。正常每个切入点独立新开一次，专项实验可各开三次。使用无语义任务名和路径，传对应 message 和中立交付位置。作者只在自己的会话里反复推演，交一份完整构思。美术首轮由调度发出 role=art、phase=ideation 的匿名包，使用返回的随机 task_name，调度负责把回传作品保存到写集。
- 每案一个 UTF-8 Markdown 文件。首段用相对位置、连通关系或字符草图表达整房，独占一行的 `---` 后写玩家行动、后果、回访及待证问题。首轮不填标题、坐标清单或机关专用字段。原 geometry 命令 `freeze` 仅兼容历史施工资料，不能用于新房首轮。
- freeze_concepts 接收 4 或 12 份稿件，随机编号。调度核对匿名性，私下留存作者对应关系。只给总监 outline 下的空间关系。observe 封存初读后，给同一位总监 details 中的玩法。以下示例按假定编号演示，实际逐案使用总监原文。示例、评法和后续提炼材料都不发给首轮作者。
- 收稿后需要向人展示或深化空间时，用 followup_task 请原案关卡设计 Agent 自绘极简交互 SVG 评审草图。仅当原作者不可用时，另派独立关卡设计 Agent，只给同案绘图所需的最少匿名材料。图随对应版本单独交接，遵守原有揭示顺序，不改变首轮稿件格式或总监裁决流程。

### 总监提炼与二次创作

概念稿揭示后不能直接 select。总监定下值得守住的体验，逐案提炼玩家行为、后果和取舍。只试与主体验相容的机会，可以不混搭。下例让 03 的玩家在岔口也能像 01 那样看清局面，舍弃 04 的锁路做法，以免玩家看懂后也无法改道。调度按总监原文记录。

```bash
group=build/r1/group
cat >build/r1/distill.json <<'JSON'
{
  "base": "03",
  "core": "玩家读懂对岸平台的节奏，自己判断走上桥还是下道。",
  "findings": {
    "01": "玩家在坡顶看清两路再下跳，判断有据，但一次看尽了终点。",
    "02": "玩家绕入侧室试踩，凭远处回响确认捷径，直走则错过反馈。",
    "03": "玩家隔窗预判平台到达时机，能抢上桥，走到岔口却可能忘了节奏。",
    "04": "玩家落下后退路封闭，下跳前会更慎重，却无法根据新发现改道。"
  },
  "brief": "怎样让错过第一次观察的玩家到分路时仍能自己判断平台节奏，又保住提前看懂就能抢上桥的好处？"
}
JSON
python3 tools/work_selection.py "$group" distill build/r1/distill.json
# 仅将 author.md 正文交原作者，收到完整双段新稿后存为 build/r1/new.md
python3 tools/work_selection.py "$group" rework build/r1/new.md
# 假设原作者在岔口增加一处窄窗，总监对照后决定采用
python3 tools/work_selection.py "$group" decide revision '同入口同能力直跑，原案漏看后只能猜，新稿可从窄窗再判断，早看仍能抢上桥。代价是分路处可能停步。灰盒测直跑能否读清、回程会否误停。'
```

- 调度在 distill 前核对 brief，若暴露来源、署名、路径、他案内容或指定解法，交总监重写后再封存，调度不改稿。用 followup_task 只将 author.md 正文中的原案与脱敏问题发回原作者。跨会话等原因导致原作者不可用时，独立新开关卡设计 Agent，仅给同案匿名事实与 author.md 正文。作者独立二创，可试后放弃借用。rework 保留原案，生成 revision.md。
- 同一总监按相同来向、能力与经历对照首遇、最快走法、失手、逆行和适用回访，说明实际改变的选择、增益、代价和待测。保留原案用 `decide original '对照依据和待证'`，选新稿用 `decide revision '对照依据和待证'`。揭示后至裁决前随时可用 `revise 编号 原因` 指定返工或 `reject 原因` 全退，均结束本轮且无入选稿。返工只回传该稿与具体疑问，补稿用新目录重新匿名。

### 胜出稿合流

- 只有 decide 才产出唯一胜出概念。后续任务用 room 与 selection 绑定 group.json，仅把 selected.json 送去合流。概念文件中的 outline 与 details 是文本。关卡与构图此时才结合题材、玩家尺度、入口和屏幕关系制作等比例整图、标注版、关键机位及接缝校验。进入正式实施前另核[授权与阶段验收](../bible/room_authoring.md#接续与阶段验收)。匿名概念无法单独放行正式制作。
- 关卡深化与场景构图使用同一份空间。先对齐关键镜头中的地面、净空、视线、地标、可行动信号与危险轮廓，再按需分派机关、遭遇与表现。需要调整碰撞时由布局负责人统一改。灰盒只做入选案，按真实角色、能力与镜头探路，测最短绕过、失手恢复、反向和适用回访。合屏后复查同机位。总监据实际体验保留、返修或重选。
- 先冻结供玩家看的版本，首遇独立封存，再将可定位的反馈送玩法、美术与技术分别核查。截图、录屏、真实输入、设备实测和用户认可分别注明。未实测的路线保留缺口。独立观察若与作者意图相反，先定位可见信号与实际后果，不能通过补发攻略消除问题。

## 派工与恢复

计划示例。队列放在对应工作线的 dispatch.json，临时演练放 build/。不要把含活动回执的队列外发给其他人。源文件和录屏按不同任务冻结。

```json
{
  "goal": "复查入选案的首访可读性",
  "tasks": {
    "film": {
      "role": "integration", "phase": "production", "room": "P06",
      "selection": "build/r1/group/group.json",
      "brief": "生成当版无调试信息的首访片段",
      "rules": ["保留实际速度"], "free": "选择采集方式",
      "accept": "版本可追溯且路径可复测",
      "needs": [], "read": [], "write": ["build/r1/player.mp4"],
      "review": {"mode": "blind", "brief": "在哪一刻会犹豫", "read": ["build/r1/player.mp4"]}
    }
  }
}
```

```bash
board=build/r1/dispatch.json
python3 tools/dispatch.py -b "$board" init build/r1/plan.json
python3 tools/dispatch.py -b "$board" start film capture_a
python3 tools/dispatch.py -b "$board" submit film "$worker_token" '同版实机轨迹与录像位置'
python3 tools/dispatch.py -b "$board" review film observer_a
python3 tools/dispatch.py -b "$board" reject film "$review_token" '具体时刻与现象' '玩家影响' '复测条件'
python3 tools/dispatch.py -b "$board" status
```

- 作者用 start 回执 submit。独审另起 review，审核回执用于 `approve 任务 回执 证据` 或 reject。回报控制在 300 字内，列状态、交付位置、证据、风险与下一动作。盲审只给当轮输出的脱敏媒体，文件名、画面、问题均需人工排除剧透。同行用 peer，role 可指定 gameplay_review、art_review 或默认 quality。同行核对合同和证据，独审不写作者文件。
- 退回时给现象、影响、复测要求，作者自主决定修法。新作者 start 重交，再换审核者。美术首轮用 phase=ideation、role=art，重派时自动换空目录并更新后继引用，不转交上轮作品或评语。连续两轮同一问题先找另一专业定位根因，通过 `split 任务 子任务表.json` 插入前置交付，原任务承担整合。子任务表即 tasks 的键值结构。调度者负责判断是否同一问题。
- 指纹覆盖输入、房间、角色入口、知识、选稿、交付和审阅文件。过期会阻断下游。先停止受影响的在途写入，再用 `reset 任务 原因` 回收该项及后继。不可推进用 `block 任务 原因`。已退问题继续保留，原样重交拒收。全通过且完成集成复测后用 `finish 证据`。工作线只保存可恢复的当前结论和下一步，不复制任务状态。
