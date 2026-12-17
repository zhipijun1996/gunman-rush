# 自主协作 V1.3

## 收到“开始工作”

主 Agent 负责拆分、派发、核对回执与跟踪依赖。采集、送审和验收归档交子 Agent。创意总监负责同一区域的体验和选稿。独立观察者记录第一反应，专业审核者给出通过范围或可复现的问题。用户确认区域方向、重大变更和最终里程碑。普通选稿与打磨按用户实际授予的房间范围执行，不补造授权。未覆盖的工作先做可逆试验。

1. 运行 `python3 tools/dispatch.py status`。按用户点名的目标、对应的未结工作线、[任务表](tasks.md)中依赖已满足的进行中或就绪项目依次匹配。同级取表中首项。多队列用 `-b` 明确指定。无队列就由调度者从目标生成计划，不让用户自己拆。无已授权目标时只报具体决策缺口。
2. 先写本轮要证明的一个结论，再反推最小可验证交付件。凡需换专业、需先验证假设、会争写同一文件、无法一次独审或超出角色预算，继续拆分。探索结论未知就只排到下一次取舍，后续再加。能并行且写集互斥的任务一起开，满员分批。共享文件留给一个整合者。正式内容与试验分离。
3. 回收结果后核版本与范围，优先放行已满足依赖的工作，再处理退回项。循环到目标通过、到达用户保留的决定或没有可推进项。中断时保存[交接](templates/cloud_workline.md)。新会话重新核对分支、在途人员和证据，丢失的在途工作按 reset 回收。队列 CLI 只生成消息和记录状态，实际派工由当前 Codex 会话调用工具，离开会话不会后台自行工作。

## 上下文与人选

- 执行 `python3 tools/work_roles.py 角色 --skill 技能名`。省略技能名取该角色首项。[角色表](roles.json)为唯一映射，每包一个 flow 和一个仓库 Skill。预算是整个任务相关上下文的目标区间，工具对入口按 UTF-8 字节数除三粗估。超量先去历史与重复资料，再拆任务，保留硬约束。缺资料只请求“缺什么，影响什么”，补入批准的最小事实后重发。
- 新任务用 `spawn_agent` 的 task_name、message 和 `fork_turns="none"`。不复制完整对话、队列、其他人的自评、原始日志。回执号放在消息里，不另传给工具。每份首稿、两位顾问、首遇和各项独审均分别新开，二创续用原作者。总监在同区用 followup_task 延续，转区、不可用、上下文过长时仅交接区域承诺、近期体验、未兑现线索、待决取舍与用户授权。总监不兼任独审。
- 默认沿用当前模型与推理设置。用户指定差异化配置时先查本次可用模型和深度，只有独立新会话才设置相应字段。不可用时说明实际采用值。记录真实配置，不宣称同模型多份草图代表多个模型。工具或权限缺失时继续可做项，不把主 Agent 自评签成独立审查。
- [知识索引](knowledge/README.md)按角色、阶段和区域返回摘要。首轮只投放游戏身份、必要事实与匿名意图，合流时才给相关专业明确认可的参考及其适用范围。盲审不拿知识。索引只用于找依据。经验先候选再复核，不把一次成功变成每间房的配方。共享工作区的阅读隔离依赖消息与角色遵守，非文件系统沙箱。发现误读、提前揭示或作者信息泄露，废弃该轮受污染的独审并换人。

## 整房与美术

### 先决定这段旅程的作用

总监和 world 先分清三件事。**硬职责**是用户、世界行动与正式系统要求玩家经历或能完成的事。**软意图**是可以被更好方案替代的体验假设。**历史实现**只作为比较材料。例如封闭连战要在同一处经历换波，旧敌群的配比、坐标和镜头倍率由新稿重选。准备时对照锁包、正式房间 sites、战区、镜头、玩家能力和本轮用户决定，核对匿名硬职责的覆盖范围。自动提取只识别已支持的结构，空结果不证明无要求。来源冲突时按当前明确授权处理，缺少投影就先补中性表述与测试。选稿、二创和退修都需保住职责；全部偏题可全部退回。

沿实际邻接与能力状态安排区域节奏。world 核对可达的来向和去向，总监在区域交接里用几句话记下玩家刚做了什么、此处值得经历什么、下一段如何接续。相邻房重复同一动作或连续施压时，判断重复是否有发展。支线逆行、回访与主线节奏不同时，标明本次取哪条路径，其余留给实走。没有可靠信息就不填，不按房间面积推断类型。

| 首要使命 | 着重判断 | 起稿建议 |
| --- | --- | --- |
| landmark 地标 | 经过时怎样逐步看清并记住这个地方 | duo |
| connector 连接 | 来去是否顺畅，切换是否自然 | solo |
| play 游玩 | 每条主要走法沿途如何形成有变化的局面 | duo |
| explore 探索 | 各分支的发现如何串联，尽头与回程意味着什么 | studio |
| feature 特色 | 特色如何改变玩家的体验，离开亮点后怎样 | studio |
| service 功能叙事 | 停留、理解、使用和再次离开是否自然 | solo |

`mission.primary` 表达首要使命，可用 `secondary` 列出兼顾项。`before`、`after` 可记录相邻节奏，代号为 calm 舒缓、build 渐紧、peak 高压、release 回落。总监可用 `mode` 覆盖建议，solo 单稿、duo 双稿、studio 四稿。按创意分歧与风险决定成本。尺寸、使命与人数互相独立。保留自由构思，作者可说明何时应改变意图或舍弃次要目标。用户拍板的区域方向、重大变更与正式验收另行确认。

以下以兼顾游玩的探索房演示。旧合同不写 mission 仍可四案起稿。plan 输出只供调度和总监使用，deepen 是可选深化分工。首轮只分发 prepare 为各人生成的消息，包含匿名硬条件和由代号投影的短意图。禁发房名、描述、题材、区域名、机关名、原布局、自由简报、案例和派工人数。第一轮无需为满足类型凑齐道具。

```bash
mkdir -p build/r1
printf '%s\n' '{"entry":"d005","goal":"d006","abilities":[],"history":["recoil","patrol","optional"],"stage":"早期","mission":{"primary":"explore","secondary":["play"],"before":"calm","after":"build"}}' >build/r1/contract.json
python3 tools/work_mission.py plan build/r1/contract.json
python3 tools/work_selection.py build/r1/jobs prepare P06 build/r1/contract.json
# 分发四份消息，分别收齐同名 .md 和 .svg
group=build/r1/group
python3 tools/work_spatial.py "$group" freeze P06 build/r1/a.md build/r1/b.md build/r1/c.md build/r1/d.md --contract build/r1/contract.json --counter
# 先只给总监 outline/ 下的匿名图文。以下初读仅演示格式
python3 tools/work_selection.py "$group" observe '01 先登高，能否折返？02 会绕进侧室，出口通哪？03 想靠窗看对岸，岔口还能看见吗？04 先走下层，上层能回来吗？'
python3 tools/work_spatial.py "$group" expose
# 独立收回两位顾问意见后
python3 tools/work_spatial.py "$group" advise build/r1/space.md build/r1/play.md
```

- entry、goal 是真实接口 ID，abilities 只列首访已持有的 W/H/D/Q。可选 stage 为早期、中期、后期，history 可从 recoil、timing、patrol、optional、shortcut、return 中选已确认的接触经历。不推定玩家一定学会。派工前检查首访出入口和区间方向、所需能力及本房可得能力。匿名剧情条件是否满足仍由总监核对。室内门的 entry_reference_world 只作参考，不能当成已验证出生点。新的动作和系统联动需单列假设。无法表达的硬条件由调度另派工程补匿名投影与测试，不能把原档塞给作者。
- 依 prepare 返回的 packets 数量逐一派 ideation 作者，每人独立负责整间房的空间与玩法。用无语义任务名和路径，只给对应 prepare 消息和中立交付位置。每版亲绘同名无字、无署名 SVG，格式见匿名包。UTF-8 Markdown 首段只写空间关系，独占一行的 `---` 后写玩家行动、后果、回访与待证问题。不填标题、坐标清单或机关专用字段。另行委托的 art 匿名美术试验不代替空间顾问。
- 用 work_spatial.py 在 build/ 下的新目录封存对应数量的图文。`--counter` 在亮点可能遮蔽其余旅程时增派反向审核，和选稿人数无关。`--contract` 复用 prepare 的同版条件，原文件不外传。调度核对匿名性、同版关系，私存作者映射。先只给总监 outline/ 下按编号的 md 与 svg，逐案记录第一眼的去向、关系与疑问。observe 封存前不看玩法。历史 work_selection.py 的 freeze、freeze_concepts 不单独用于新整房。
- 单稿也要 observe。揭示后若值得直接验证，按总监原文执行 `python3 tools/work_spatial.py "$group" select '取舍理由与待验证的问题'`，跳至胜出稿合流。也可退回或升级到下述顾问与二创流程。多案不得直选。
- expose 后分别派两名独立顾问，各自只读其角色入口和同名目录中的匿名事实与本轮各稿。composition 只看空间段与剪影，按正常视域辨认开口、留白和遮挡，不加载旧画风、精细资产或题材。challenge 看完整匿名图文，推演玩家行动、取舍、失手和回程，不塞局部挑战。彼此隔离，不发总监初读。各按编号交独立意见到目录外。advise 绑定两份意见后，才将玩法与两路意见交同一总监。
- 收齐该步所有参与者的最终交付回执后再封存。封存后若依赖文件发生变更，即使只改了一个字，也要保留原证据，从最早受影响的步骤重开复审，逐项重新验证依赖该版本的后续审核结论，禁止改写哈希绕过校验。
- 本节路径均相对仓库。保留同案各版原件，使用新路径交新稿。示例、来源和评法不发给作者。调度只核材料、记录原文与重派，不替专业角色改稿、代画或裁决。

### 总监提炼与二次创作

多案或已派顾问的单稿走本节。总监定下值得守住的体验，逐案提炼玩家行为、后果和取舍。只试与主体验相容的机会，可以不混搭。下例让 03 的玩家在岔口也能像 01 那样看清局面，舍弃 04 的锁路做法，以免玩家看懂后也无法改道。调度按总监原文记录。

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

按选定版本用 room 和 selection 绑定 group.json。调度包自动附入选正文、对应 SVG 与匿名意图。只读点名的文件。由作者承接 level，按需给该专业认可参考，旧图与评语不随包广播。短连接可以一人统合，复杂分区可以分派，最终几何始终由一位整房主设计师合并。必要时允许重开构思。

- 先从总监的主次使命和相邻路段出发。主设计师沿最快合法走法、主动绕行和回访串起整房。大型探索可分开推敲内部空间，只给各作者相邻入口、玩家带来的信息和状态、去向及可改边界。各尽头的收获可以是视野、线索、近路或新理解。合并后从一段实际末态进入下一段，检查互相看见、影响和重新辨认的关系。
- challenge 从起点到终点推演连续游玩，玩家为何观察、改变走位、行动或喘息。encounter 按需核对已有敌人、危险面与环境行为。地形与动态行为共同设计。可以调整空间、收短路段、移除无用威胁或保留安静。特殊机制只深入了一处时，另外看每条路余下的部分。无需为房间类型发明新机关。
- composition 在整房、局部、实际跟随镜头与角色动作之间来回看，允许提出空间替代方案。engineer 隔离测试预警、动作余地、镜头遮挡、失误和恢复。灰盒中承担压力的行为需可体验，替身和未实装部分单列。按[制作方法](../bible/room_authoring.md#布局与构图)保留同版布局、风险试验及未决事项。正式制作另核[阶段授权](../bible/room_authoring.md#接续与阶段验收)。

### 区域合流与二创

总监先对照选稿和原始职责，差异会改变世界进程或房间功能时回到最早分歧处。由遭遇作者按[选库与原创试作](encounter_craft.md)查该处可用行为、邻近用法与状态寿命。让作者改组合、试新物种或删掉干扰，避免为证明用库而填满空间。保留最终选用理由和行为来源，不把目录送回首轮。

**镜头与玩法一起试。** 先确定角色尺度下必须同时看见什么，再选择现有跟随、分区、过渡带或固定竞技框。封场取景随战斗切换，试吊在边缘、顶点变向、贴闸、波间换位、战后回望及复入。比较镜头切换前后能否瞄准、辨别下一处威胁与落脚点。看不清先改遮挡、出怪位或战区，别只缩小角色。普通房按风险取舍。

区域房在胜出稿确定后，首次布局前恢复区域信息。已通过的实验也可从原封存组接续。首轮匿名包、顾问与首遇不读这部分。先恢复玩家在这一带经历过的事和已确认的方向。只给创作者与本房有关的事实。旧房名、旧方案、完整设定集和案例无需带回。

总监给一段自由提议，明确想守住的体验和仍不确定的判断。主设计师可以改剪影、路线或因果，也可提出更好的解释。下列问题用于寻找最值得试验的地方，不按项计分，不要求每间房配机关、宝箱或区域标志。

- **区域身份**。只看普通行走时的一屏，在什么地方，为什么这里会长成这样？对比拿掉地名后还成立的自然规律、空间尺度、生活痕迹。区域可以有安静、封闭或反常的地方。
- **交互可读性**。用户对各房的偏好是「除了教学关，尽量减少文字告诉玩家怎么做，应该让玩家自己发现」。保留必要的无障碍提示和对话。让未见答案的人自选动作，先记录预期，再看尝试后的变化。允许好奇、误读和发现。优先修正反复误触、反馈缺失、走过才看清等阻碍行动的问题。
- **探索动机**。为什么会愿意偏离直路？比较错过、绕行和重逢后的实际区别。视野、新知识、情绪、捷径、资源都可能成立。若承诺改变通行或给出收益，用同入口、能力与相关状态验证。区分局部效果、已接入的系统和占位。

以隔离目录接续，`direction.md` 为总监当轮自由正文。原选稿和旧审核留在原组。区域组另行锁定来源、提议和历史，当前版本重新交布局与动态证据。未绑定确认来源的区域明确列为未知，不能把提议当作已获用户确认的设定。

```bash
# 保留原 group.json 供选稿引用。后续空间操作使用新目录。
source_group="$group"
group=build/r1/regional
python3 tools/work_spatial.py "$group" region "$source_group" build/r1/direction.md
python3 tools/work_spatial.py "$group" focus level
```

只将各角色自己的 focus 交给本人。创作组能看到总监提议，审核组不看解答。盲测仅给无标注画面、可用操作和必要来向，不提前说要找什么。首遇封存后，独审先拿角色入口与同版实机，自行留初读，再给各自的区域 focus 作对照，最后才看首遇记录。总监结合相反证据决定保留、调整或退回。失误能自行恢复或误解带来另一种发现时，允许保留并记录代价。

### 怪物试作与独审

单独发想物种时，派 enemy 自由构思，只给必要事实和硬职责。首轮不发设计卡、案例、审题或预设解法。整房首稿仍按匿名流程，选稿后才按需派物种试作。到取舍时，作者和总监从[习性与玩家决定](encounter_craft.md#让怪物有自己的习性)挑有争议的假设去试。可以删减、保留反例或换个问题，不按答案数量评优。

- 物种习性交 enemy，首领指定 boss-creator。地形或同场配合交 encounter。首遇另派 blind，只给脱敏实机和中性问题。封存当版原文后另开 gameplay_review，排除作者、实现者、首遇和裁决者。
- 独审先看同版无标注实机，留下自己的预期、动作和所见后果，再给本职问题、行为意图与对照，最后看首遇原文。针对承诺试反例，指出原判断哪里成立、哪里失效。没有实机只记假设和待测点。
- 整房可用 `python3 tools/work_spatial.py "$group" focus enemy` 派普通物种试作。登记下节的 `first` 且独审交回初读后，用 `python3 tools/work_spatial.py "$group" focus gameplay_review --enemy` 取当版问题，沿用玩法复核回执。工具核首遇和版本，初读先后与人员身份由调度核对。
- 单独试作不建整房组。用 `python3 tools/work_feedback.py enemy` 查分工，分别用 work_roles 取入口。队列可把同版脱敏材料单列为 blind 审核，封存回执只确认观察已留存。后继对照任务依赖该项，使用 peer 与 gameplay_review。若消息含解答或复测点，只在初读后补发，或单列为定向复测。
- 退回给片段、输入、影响和复测条件，作者自定修法。按因从物种、编排或采集返工。改版换人重做首遇和独审，揭示后在同来向复测原反例，再试其他合法走法。游戏规则、经济或正式绑定另按原有流程验收。

### 动态证据与分工

冻结同版构建、全景和真实跟随镜头的原速整程。按实际走法保留连贯行程，包含转场、回头、失败与空段，剪辑后的亮点不能代替整程。记录版本、来向、输入、假设与未验内容。首遇先用脱敏材料和中性问题，先记观察再给其他人看。专审人员互相隔离，先沿无标注画面判断、再看全景和首遇。制作者、前轮顾问不能签独审。

- art_review 沿角色视野查占屏、空间层次、视觉落点与预警。gameplay_review 查各走法的压力、抉择、操作变化、失手和回程。启用 `--counter` 时独立 quality 同时检查撇开主要亮点后最弱的一段。审查者可提出删减、变化或留白的理由，不按事件密度打分。独审交定前互不看结论。总监最后对照使命裁决。
- 正常速度与逐帧检查分开。可选 `python3 tools/work_journey.py 路径.csv --source script` 索引长移、停顿、折返和镜头占比，按当前参数覆盖 `--hz 60 --view 800 450 --body 24 36`。CSV 必须有连续 tick 与 x,y,cx,cy。脚本停留不等于犹豫，折返投影不等于原路。工具不判断趣味，正文仍需说明时间换来了什么。
- 合流后按需用 focus 获取封存版本的一个角色问题，只有被派的人收本职问题。匿名构思和首遇仍走各自专用入口。仅调度者保留身份映射，同一人跨版本沿用同一代号。审核的独立性与媒介真实性仍需核对实际派工和回执，工具无法鉴定谁真正看过录像。

```bash
python3 tools/work_spatial.py "$group" focus challenge
python3 tools/work_spatial.py "$group" layout build/r1/layout.md build/r1/feasibility.md
python3 tools/work_spatial.py "$group" build v1 build/r1/room.zip build/r1/run.mp4 build/r1/panorama.png
# 调度给首遇原文附上真实身份代号、观察方式和本次构建指纹
python3 tools/work_spatial.py "$group" first build/r1/first.json
python3 tools/work_spatial.py "$group" focus gameplay_review
python3 tools/work_spatial.py "$group" review build/r1/space-review.json
python3 tools/work_spatial.py "$group" review build/r1/play-review.json
# 只有启用 --counter 的批次登记这份反向审核
python3 tools/work_spatial.py "$group" review build/r1/counter-review.json
python3 tools/work_spatial.py "$group" review build/r1/director-review.json
python3 tools/work_spatial.py "$group" status
```

- 首遇交 `{"fingerprint":"当版指纹","reviewer":"独立代号","basis":"frames","notes":"未经提示的首遇原文和局限"}`。可多份。之前已见过该房的人不能担任首遇。
- 专审交 `{"fingerprint":"当版指纹","role":"art_review","reviewer":"另一代号","basis":"realtime","segment":"直穿 06–11 秒","verdict":"rework","notes":"转身后前景遮住回程台，需复看转身落脚"}`。basis 用 play 亲自操作、realtime 连续原速观看或 frames 抽帧。技术回放和截帧可发现问题，意见须注明实际覆盖范围。总监只交 fingerprint、role=director、reviewer、verdict、notes。
- verdict 取 pass 或 rework。至少一位独立专业复审须以 play 或 realtime 覆盖整程。启用反向审核时，quality 本人需满足这一点。若只缺动态核验，可在总监签字前另派同角色以新文件补验原本仅看截帧的通过意见，保留旧记录。状态中的 live 表示这项媒介条件，outstanding 列未交角色。缺证留待验，无权代签。历史批次带 legacy 时仅展示当时结论，不能当作新版验收。
- 任一退回都不能被另一人的通过覆盖。找最早受影响环节，按因回到创意、构图、制作或证据采集。停写、reset 受影响任务及后继，交新路径与版本，修改布局时重新登记布局和试验。复测退回点及其上下游，重新观察完整走法，首遇与专审另开。合屏后再核同机位。技术、设备、真人与用户确认另列。

### 系统整合独审

创意试作获认可后、正式制作前，由调度用 `python3 tools/work_roles.py system_review` 单独派发。给认可范围和来源、当版试作、可检索的相关目录或文件。按需沿[模块导航](module_map.md)核正式入口与实际消费者，含涉及的奖励、掉落、存档和音效。无需把系统清单发给首轮作者或首遇。只涉及局部编排时简述边界即可。

制前把复用、扩展、新入库或房间专属的依据和待证问题交对应专业。不得以房内专用脚本替代正式物种。保住认可的体验，方向分歧交总监。接入后另开全新 system_review，给正式版本、受影响的消费者与同版复现证据。两次均用 `fork_turns="none"`，排除作者、实现者、调度和裁决者。旧版或同房其他实现不能自动签收。小改明确核验差异与依赖后可只复测受影响范围。未验或退回项先交责任人处理，再换人复核。独审通过不替代灰盒、正式资产或用户授权。

可直接用上述入口交短意见。使用 dispatch 队列时，在已认可试作的交接任务和接入任务分别设 `review.mode=peer`、`review.role=system_review`，brief 写明制前或接入复核，review.read 列出当版依据和相关消费者文件，接入任务用 needs 依赖前者。按下文 review 派发，材料不足补齐再审。队列校验同队列新名字和文件指纹，真实身份、认可范围与结论由人核实。

### 从可玩灰盒到正式房间

**先验灰盒。** 构图、轮廓、预警反馈和现成角色可提前介入。正式环境绘制、精细动画和装饰合成在灰盒通过后派发。按[灰盒验收](grey_gate.md)核对同一版职责、实走证据与授权。特殊房另开独立 quality 会话做职责复核，先给原始来源和用户决定，再逐项实查。不得用无提示首遇或反向审核兼任。原本要解决的问题即使在新方案中被删掉也必须指出。调度在总监终审前收齐同版证据回执，未通过则按因重派。用户已指定先审时，提交手机整房图和实机记录后停在待确认；用户批准当前版本后才可继续。普通授权内无需逐房额外请示。

调度先标明本轮交付的是灰盒、视觉样板还是正式房间。前两者可以在隔离副本中完成。下次接续时对照房源、角色配置、接缝、版本和授权范围，复用仍然有效的成果。安静连接段可合并执行。

胜出稿合流后，总监提出要验证的问题，调度按风险选人。每包一份流程和一个技能，只补相关机位和事实。

| 正在判断什么 | 对应角色和材料 |
| --- | --- |
| 换区如何延续画法，合屏后还能认清什么 | art 定方向，environment 试合成。取[已选画风](../bible/dawn_style.md)中适用的对照机位 |
| 运动中何时看清危险、落点和余地 | composition 试镜头，encounter 试同场压力。涉及物种才给 enemy 相关招式和场地 |
| 动作如何带出后果，失手能否纠错 | animation 对照事件与进度，engineer 核对实际输入、恢复和状态提交 |
| 返工改对了吗 | 按[独审范围](#独审覆盖范围)另派复核。先留独立判断，再给相应基准。调度核同版回执，总监裁决 |

1. **保护玩家在画面里需要看懂的东西。** 合流时构图人员和主设计师先从角色高度试空间。记录最可能看错的一处及预期后果，给美术保留选择表现手法的余地。灰盒同版实走后，再交环境美术实际踏面、关键机位和可变状态。画面若需要改动走法，交主设计师重新试走。
2. **先做一段能暴露问题的合成。** 以现有角色、动作与跟随镜头经过一次关键状态变化。环境、动作、光影与特效可按需并行，约好谁提供时序、位置、遮挡及已接受的事件。先看正常速度下人物和目标能否辨清。可关闭单层找原因，也可直接删掉抢读的效果。局部通过后仍要走完整房。
3. **对照最可能改变判断的两种经历。** 例如参与支线和跳过支线的玩家，从各自真实末态走进下一段。若只在完成支线后才懂得回程，核对这是否符合设计。实机改版可沿同一输入和机位复看，玩法或镜头改变时标出分歧，不能强求轨迹相同。整程独审、首遇与返工沿用上节。性能按设备与计时范围另记。
4. **收尾按交付范围办理。** 隔离样板写清留用理由、用户确认范围、待验项和下一步。正式房先核对授权与当前房源，按[阶段验收](../bible/room_authoring.md#接续与阶段验收)登记设计、实现、美术、独立对照，实测真实来向、出入口、恢复及涉及的持久状态。执行 `python3 tools/room_review/room_production.py check 房号 --stage delivery`，逐项核对输出的状态和证据。命令执行成功不表示每项已验。整房批准由用户确认。

调度和总监可按需查[两房接入取舍](worklines/autonomy/m5-production.md)。仅复查试作时再查[平原经验](knowledge/dawn.md)或[合成细节](../../experiments/art2/craft.md)。案例不随匿名包、首遇或独审初读下发。

### 采集与人工送审

按实际任务选用现有 integration 角色，每包只取一个技能。采集、交付分别新开 `fork_turns="none"`，与同轮首遇、各独审和总监分开。已有同版有效原件时直接派交付。没有录制或送审需求的任务不增加步骤。

| 调度命令 | 独立写集与回交 |
| --- | --- |
| `python3 tools/work_roles.py integration --skill review-capture` | capture 录原速整程、全景原图、原声，转码并核对时码。清单含版本、摘要、复现命令、输入、实际范围及未验项 |
| `python3 tools/work_roles.py quality` | 独立核对同版原件和技术范围，退回时标位置、影响和复测条件。首遇与专业独审仍走[动态证据](#动态证据与分工) |
| `python3 tools/work_roles.py integration --skill review-delivery` | delivery 整理手机页、试玩包、按授权部署与提交人工审核，核实际入口和提交凭证。用户决定后同职责另包归档 |

主调度只收 300 字以内的回执号、状态、构建指纹、入口或原件路径、退回点及下一步。不打开原片、原图、长日志，不转述专业结论或代签。各人从指定位置直接取同版材料。首次观察仅收脱敏玩家材料，采集清单和专业意见另存。交付整理可提前准备，提交前按本阶段要求核对独审与总监原件。调度只原样呈交用户入口和待决原文。

派工只授权任务包写集。部署、外发各核用户明确授权及目标，不能用队列通过代替。未获授权时保留本地交付件，禁止对外发送。提交凭证记录实际渠道、时间、版本和可复查入口。已提交仍待用户决定。delivery 将最终验收原文或出处、对应版本、具体范围、退回和未决项归档至新文件，保留旧版。区域方向、重大变更和最终里程碑由用户确认。

## 派工与恢复

以下为本地采集与整理示例。把当版构建、存档、采集入口等实际输入逐一列入 read。原件与清单可打包，盲审另交脱敏副本。正式提交与用户决定归档按实际到达的阶段另派，用新写集绑定上游证据。队列放在对应工作线的 dispatch.json，临时演练放 build/。不要外发含活动回执的队列。

```json
{
  "goal": "备好同版人工审核材料",
  "tasks": {
    "capture": {
      "role": "integration", "skill": "review-capture",
      "brief": "录制首访和失误恢复，核对原片与转码",
      "rules": ["保持原速和正常机位"], "free": "选择采集方式",
      "accept": "同版可复测，时码与原片相符",
      "read": ["build/r1/room.zip"], "write": ["build/r1/media.zip"],
      "review": {"mode": "peer", "brief": "复查版本、来向、转码和时码", "read": ["build/r1/room.zip"]}
    },
    "delivery": {
      "role": "integration", "skill": "review-delivery",
      "brief": "整理本地手机审核页和试玩入口",
      "rules": ["不部署、不外发"], "free": "安排对照顺序",
      "accept": "整图、播放和试玩可用，记录待验项",
      "needs": ["capture"], "read": ["build/r1/room.zip", "build/r1/media.zip"],
      "write": ["build/r1/review.zip"],
      "review": {"mode": "peer", "brief": "复测手机入口和同版关系", "read": ["build/r1/media.zip"]}
    }
  }
}
```

```bash
board=build/r1/dispatch.json
python3 tools/dispatch.py -b "$board" init build/r1/plan.json
python3 tools/dispatch.py -b "$board" start capture film_a
python3 tools/dispatch.py -b "$board" submit capture "$worker_token" "$capture_receipt"
python3 tools/dispatch.py -b "$board" review capture check_a
# 按独审原文二选一。退回时重派采集，禁止启动交付
# python3 tools/dispatch.py -b "$board" reject capture "$review_token" "$finding" "$impact" "$retest"
python3 tools/dispatch.py -b "$board" approve capture "$review_token" "$check_receipt"
python3 tools/dispatch.py -b "$board" start delivery page_a
python3 tools/dispatch.py -b "$board" status
```

- 错版或漏录时停写并从最早受影响任务 reset，保留原件，新目录重录、复核，重新派发受影响的独审与交付。若需更换队列中的固定输出路径，用新目录和新计划，旧回执不沿用。仅转码失败且原件同版完整时只重转并复核受影响的派生件。仅页面失效则只退回交付。提交后发现不符，记录失效版本及后继更正，重新送审。

- 作者用 start 回执 submit。独审另起 review，审核回执用于 `approve 任务 回执 证据` 或 reject。回报控制在 300 字内，列状态、交付位置、证据、风险与下一动作。盲审只给当轮输出的脱敏媒体，文件名、画面、问题均需人工排除剧透。同行用 peer，role 可指定 gameplay_review、art_review、system_review 或默认 quality。同行核对合同和证据，独审不写作者文件。
- 退回时给现象、影响、复测要求，作者自主决定修法。同一职责与范围优先由了解本次制作的原作者复修，必要时换人接手。每轮独审换人。美术首轮用 phase=ideation、role=art，重派时自动换空目录并更新后继引用，不转交上轮作品或评语。连续两轮同一问题先找另一专业定位根因，通过 `split 任务 子任务表.json` 插入前置交付，原任务承担整合。子任务表即 tasks 的键值结构。调度者负责判断是否同一问题。
- 指纹覆盖输入、房间、角色入口、知识、选稿、交付和审阅文件。过期会阻断下游。先停止受影响的在途写入，再用 `reset 任务 原因` 回收该项及后继。不可推进用 `block 任务 原因`。已退问题继续保留，原样重交拒收。全通过且完成集成复测后用 `finish 证据`。工作线只保存可恢复的当前结论和下一步，不复制任务状态。

## 反馈与复测

### 用户反馈与返工

调度者保留用户原意、证据和已授权范围。每个独立现象选一类，涉及多种可能原因先走 `mixed`，让总监分派相关专业定位。用 `python3 tools/work_feedback.py --help` 查类别。结果仅供调度，不整包转发。owner 负责专业判断，consult 按需另请，fresh 逐人另开。retest 在独立初读封存后才用于对照。整房仍按当版 work_spatial 要求补齐审核。

```bash
# 地形像出口却不通。预览最早出问题的任务及后继，不写队列
python3 tools/work_feedback.py layout -b "$board" --task layout
# 整个区域的天空显得拥挤。只有一处取景受影响可用 composition
python3 tools/work_feedback.py region_art
# 支线绕路不值
python3 tools/work_feedback.py play
# 用户已明确授权本次全局画风变更，且明确要求以后沿用
python3 tools/work_feedback.py style --authorized --lasting
```

`--authorized` 只标示用户已明确确认的具体范围，不能代签。方向变更、越界与最终里程碑仍按用户实际授权。一次审美意见只修当次。仅当用户明确表示长期适用才加 `--lasting`，交 curator 记来源、适用边界与例外，经专业复核再进索引。命令只给建议，不写知识、审批或派工状态。确认影响范围后停受影响在途工作，独审退回走 reject，已结或过期走 reset。首遇只给脱敏材料和中性问题，首稿走专用匿名包，两者均不收案例、用户批评或解答。

### 延续与换人

同一队列中，任务可设 `scope`。游戏总监用 `director/global`，区域总监用 `director/region`（默认，给 region 或 room），两人分开。美术总监用 `art/global`（默认），区域美术用 `art/region`，房间美术可用 `art/room`。level、environment 按 room 延续。斜线前为 role，后为 scope。美术匿名试稿照旧用 phase=ideation，无 scope。首稿、顾问、首遇和每次独审分别新开。

```bash
python3 tools/dispatch.py -b "$board" start layout original_author --resume
```

调度者先核实原会话仍在、未受污染且有足够上下文。显式延续核本队列同角色、同范围最近一次有记录的提交、输入与产物指纹和在途冲突。将返回的 target、message 交 followup_task，仍用本轮新回执 submit。跨队列或旧记录无身份依据、依赖失效、房间或区域越界、人员不可用或上下文过长时，先按需回收在途任务，再用新名字 start，按 task_name、message、fork_turns 派发。接手人仅取当前有效事实、授权、待决问题与必要交付位置。实际人员身份、跨队列冲突和上下文余量靠调度者核实。匿名选稿二创继续走 author.md 私下映射，不能把作者身份写入匿名材料。

### 独审覆盖范围

只在需要整程验证的版本上指定主路线。起点、途经点、终点按实际顺序写入本版指纹。以下例子仅供调度，首遇前不发路线。

```bash
python3 tools/work_spatial.py "$group" build v2 room.zip run.mp4 panorama.png --route 底口 巢 底口
python3 tools/work_spatial.py "$group" status
```

专审继续用 `segment` 写实际范围。只有实操或连续原速看完该路线时，在原回执加下列字段。按同一连续记录的帧号计，首尾都算。抽帧、仅两帧、跳看或走到半途的回执不加此字段。

```json
{"coverage":{"route":["底口","巢","底口"],"start_frame":11,"end_frame":910,"continuous_frames":900}}
```

`status` 的 `coverage.full` 列整程，`partial` 列局部及范围未核实的动态记录，`frames` 列抽帧。声明路线后，至少一位专审须覆盖整程，启用反向审核须由 quality 覆盖，方有 `live=true`。总监签字前可另派同角色用新文件补验已有的局部通过意见，原证据保留，退回不可覆盖。未指定路线时 `route=null`，沿用旧媒介条件，`live` 不证明走完全程。每版按需声明，历史结论不变。

工具核对声明、帧数与版本。实际是否连续经过这些地点，由独审对照同版原片与轨迹核实。调度只核版本和覆盖回执。
