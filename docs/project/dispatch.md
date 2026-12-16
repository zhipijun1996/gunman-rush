# 自主协作 V1.2

## 收到“开始工作”

主 Agent 负责拆分、派发、验收手续、依赖和对外交付。创意总监负责同一区域的体验和选稿。独立观察者记录第一反应，专业审核者给出通过范围或可复现的问题。用户确认区域方向、重大变更和最终里程碑。普通选稿与打磨按用户实际授予的房间范围执行，不补造授权。未覆盖的工作先做可逆试验。

1. 运行 `python3 tools/dispatch.py status`。按用户点名的目标、对应的未结工作线、[任务表](tasks.md)中依赖已满足的进行中或就绪项目依次匹配。同级取表中首项。多队列用 `-b` 明确指定。无队列就由调度者从目标生成计划，不让用户自己拆。无已授权目标时只报具体决策缺口。
2. 先写本轮要证明的一个结论，再反推最小可验证交付件。凡需换专业、需先验证假设、会争写同一文件、无法一次独审或超出角色预算，继续拆分。探索结论未知就只排到下一次取舍，后续再加。能并行且写集互斥的任务一起开，满员分批。共享文件留给一个整合者。正式内容与试验分离。
3. 回收结果后核版本与范围，优先放行已满足依赖的工作，再处理退回项。循环到目标通过、到达用户保留的决定或没有可推进项。中断时保存[交接](templates/cloud_workline.md)。新会话重新核对分支、在途人员和证据，丢失的在途工作按 reset 回收。队列 CLI 只生成消息和记录状态，实际派工由当前 Codex 会话调用工具，离开会话不会后台自行工作。

## 上下文与人选

- 执行 `python3 tools/work_roles.py 角色 --skill 技能名`。省略技能名取该角色首项。[角色表](roles.json)为唯一映射，每包一个 flow 和一个仓库 Skill。预算是整个任务相关上下文的目标区间，工具对入口按 UTF-8 字节数除三粗估。超量先去历史与重复资料，再拆任务，保留硬约束。缺资料只请求“缺什么，影响什么”，补入批准的最小事实后重发。
- 新任务用 `spawn_agent` 的 task_name、message 和 `fork_turns="none"`。不复制完整对话、队列、其他人的自评、原始日志。回执号放在消息里，不另传给工具。每份首稿、两位顾问、首遇和各项独审均分别新开，二创续用原作者。总监在同区用 followup_task 延续，转区、不可用、上下文过长时仅交接区域承诺、近期体验、未兑现线索、待决取舍与用户授权。总监不兼任独审。
- 默认沿用当前模型与推理设置。用户指定差异化配置时先查本次可用模型和深度，只有独立新会话才设置相应字段。不可用时说明实际采用值。记录真实配置，不宣称同模型多份草图代表多个模型。工具或权限缺失时继续可做项，不把主 Agent 自评签成独立审查。
- [知识索引](knowledge/README.md)按角色、阶段和区域返回摘要。首轮只投放游戏身份与必要事实，合流时才给相关专业明确认可的参考及其适用范围。盲审不拿知识。索引只用于找依据。经验先候选再复核，不把一次成功变成每间房的配方。共享工作区的阅读隔离依赖消息与角色遵守，非文件系统沙箱。发现误读、提前揭示或作者信息泄露，废弃该轮受污染的独审并换人。

## 整房与美术

**第一轮只有匿名事实。** 总监在内部确认进程和来向，调度只拿房号、首访出入口、额外能力和已知经历代号生成消息。禁止转交原始 work_room 输出、房名、题材描述、区域或机关名、原有解法、示例稿和额外的自由文本。命名、环境叙事、坐标施工与对照参考留到选定后。以下演示一次普通四案派工。

```bash
mkdir -p build/r1
printf '%s\n' '{"entry":"d005","goal":"d006","abilities":[],"history":["recoil","patrol","optional"],"stage":"早期"}' >build/r1/contract.json
python3 tools/work_selection.py build/r1/jobs prepare P06 build/r1/contract.json
# 分发四份消息，分别收齐同名 .md 和 .svg
group=build/r1/group
python3 tools/work_spatial.py "$group" freeze P06 build/r1/a.md build/r1/b.md build/r1/c.md build/r1/d.md --contract build/r1/contract.json
# 先只给总监 outline/ 下的匿名图文。以下初读仅演示格式
python3 tools/work_selection.py "$group" observe '01 先登高，能否折返？02 会绕进侧室，出口通哪？03 想靠窗看对岸，岔口还能看见吗？04 先走下层，上层能回来吗？'
python3 tools/work_spatial.py "$group" expose
# 独立收回两位顾问意见后
python3 tools/work_spatial.py "$group" advise build/r1/space.md build/r1/play.md
```

- entry、goal 是真实接口 ID，abilities 只列首访已持有的 W/H/D/Q。可选 stage 为早期、中期、后期，history 可从 recoil、timing、patrol、optional、shortcut、return 中选已确认的接触经历。不推定玩家一定学会。派工前检查首访出入口和区间方向、所需能力及本房可得能力。匿名剧情条件是否满足仍由总监核对。室内门的 entry_reference_world 只作参考，不能当成已验证出生点。新的动作和系统联动需单列假设。无法表达的硬条件由调度另派工程补匿名投影与测试，不能把原档塞给作者。
- 首轮四名 ideation 作者，切入点为自由、探索、系统、动作，每人独立负责整间房的空间与玩法。用无语义任务名和路径，只给对应 prepare 消息和中立交付位置。每版亲绘同名无字、无署名 SVG，格式见匿名包。UTF-8 Markdown 首段只写空间关系，独占一行的 `---` 后写玩家行动、后果、回访与待证问题。不填标题、坐标清单或机关专用字段。另行委托的 art 匿名美术试验不代替空间顾问。
- 用 work_spatial.py 在 build/ 下的新目录封存四对图文。--contract 复用 prepare 的同版条件，原文件不外传。调度核对匿名性、同版关系，私存作者映射。先只给总监 outline/ 下按编号的 md 与 svg，逐案记录第一眼的去向、关系与疑问。observe 封存前不看玩法。历史 work_selection.py 的 freeze、freeze_concepts 不单独用于新整房。
- expose 后分别派两名独立顾问，各自只读其角色入口和同名目录中的匿名事实与四案。composition 只看空间段与剪影，按正常视域辨认开口、留白和遮挡，不加载旧画风、精细资产或题材。challenge 看完整匿名图文，推演玩家行动、取舍、失手和回程，不塞局部挑战。彼此隔离，不发总监初读。各按编号交独立意见到目录外。advise 绑定两份意见后，才将玩法与两路意见交同一总监。
- 收齐该步所有参与者的最终交付回执后再封存。封存后若依赖文件发生变更，即使只改了一个字，也要保留原证据，从最早受影响的步骤重开复审，逐项重新验证依赖该版本的后续审核结论，禁止改写哈希绕过校验。
- 本节路径均相对仓库。保留同案各版原件，使用新路径交新稿。示例、来源和评法不发给作者。调度只核材料、记录原文与重派，不替专业角色改稿、代画或裁决。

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
# 仅将 author.md 正文交原作者，收回 build/r1/new.md 和 build/r1/new.svg
python3 tools/work_spatial.py "$group" rework build/r1/new.md
# 假设原作者在岔口增加一处窄窗，总监对照后决定采用
python3 tools/work_selection.py "$group" decide revision '同入口同能力直跑，原案漏看后只能猜，新稿可从窄窗再判断，早看仍能抢上桥。代价是分路处可能停步。灰盒测直跑能否读清、回程会否误停。'
```

- 调度在 distill 前核对 brief，若暴露来源、署名、路径、他案内容或指定解法，交总监重写后再封存，调度不改稿。用 followup_task 只将 author.md 正文中的原案与脱敏问题发回原作者。原作者不可用时，另开独立 ideation 作者，仅补同案匿名事实、原图与 author.md 正文。作者独立二创，可试后放弃借用。rework 保留原案，生成 revision.md 与 revision.svg，连同原编号图文交总监。
- 同一总监按相同来向、能力与经历对照首遇、最快走法、失手、逆行和适用回访，说明实际改变的选择、增益、代价和待测。保留原案用 `decide original '对照依据和待证'`，选新稿用 `decide revision '对照依据和待证'`。揭示后至裁决前可用 work_selection.py 的 `revise 编号 原因` 指定返工或 `reject 原因` 全退，均结束本轮且无入选稿。返工只回传该稿与具体疑问，补稿用新目录重新匿名。

### 胜出稿合流

- 只有 decide 产出胜出概念。后续任务用 room 与 selection 绑定 group.json，只把 selected.json 和对应胜出 SVG 交给制作。由胜出空间作者承接 level，与 composition 在同一版等比例整图、标注版和关键机位上共同构图。此时才给题材与认可参考。按真实入口、身体和屏幕尺度对齐视线、支撑、动作净空与危险轮廓。只由布局负责人写几何。
- 定稿前由 engineer 在隔离试验中验证高风险假设，如接缝、动作极限、相位、镜头遮挡与失手恢复。反馈给两位作者再定布局。只有胜出稿进灰盒。正式实施另核[授权与阶段验收](../bible/room_authoring.md#接续与阶段验收)。正式资产另需用户批准。
- 冻结同版可运行包、整房全景和真实相机正常速度实走片段，保留影响判断的动作、反馈与动效。注明版本、起点、输入与未测项。静态拼图或脚本通关不能替代动态观察。先另开[首遇盲审](../../.agents/skills/godot-room-playtest-review/review.md)，只给脱敏玩家材料与中性问题，封存第一反应。独立首遇记录单独留证，不用攻略纠正观察。
- 再分别新开 art_review 与 gameplay_review，独立看同版动态与全景，先记判断再对照首遇。制作者与前轮顾问不签独审。空间审查追踪整房剪影、可见性和再认，玩法审查追踪行为、抉择、后果和回程。试删除、开洞、缩小和逆向，说明具体损失、保留或改进，区分假设与实测。若一段只增加路程，退回追问作用，允许删减或保留有用的空白。禁以数量、硬性密度或能通关代替创作验收。
- 同一总监结合独审和首遇裁定。三方同版通过只代表创作验收，技术、设备、用户确认分列。按因退回，核心体验失败由总监重选或重开构思，空间和视域退联合构图，动作或实施退相应专业，证据失真重采。停写并 reset 受影响任务及后继，保留旧版，按变化重做布局验证或构建。新构建重做首遇与各项审查，合屏后也复查同机位。

```bash
# 布局和风险试验交定后，登记两份记录
python3 tools/work_spatial.py "$group" layout build/r1/layout.md build/r1/feasibility.md
python3 tools/work_spatial.py "$group" build v1 build/r1/room.zip build/r1/run.mp4 build/r1/panorama.png
# 首遇另行封存后，用 build 返回的 fingerprint 逐人登记。最后交总监
python3 tools/work_spatial.py "$group" review build/r1/space-review.json
python3 tools/work_spatial.py "$group" review build/r1/play-review.json
python3 tools/work_spatial.py "$group" review build/r1/director-review.json
python3 tools/work_spatial.py "$group" status
```

每人独立一份 JSON，如 `{"fingerprint":"当版指纹","role":"art_review","reviewer":"本轮独立代号","verdict":"rework","notes":"下落时前景遮住回程台，复测正常速度转身画面"}`。三份 role 依次为 art_review、gameplay_review、director，reviewer 不同。verdict 为 pass 或 rework。任一退回即按因重做，布局、试验与构建新交件用新路径和新版本，不覆盖历史文件。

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
