# 自主协作 V1.1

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

区域总监先定本房在区域中的体验、来向、能力、节奏和回访悬念，给写有底稿的 brief.txt 和四个切入点组成的 directions.json 字符串数组。首项明确“完全自由”。其余从不同问题切入，不规定跳数、怪数、房间形状或固定机关。调度核简报中没有答案和旧稿。以单次试验为例，工作目录记作 build/r1。

```bash
python3 tools/work_room.py P06
python3 tools/work_selection.py build/r1/jobs prepare P06 build/r1/brief.txt build/r1/directions.json
python3 tools/work_selection.py build/r1/group freeze P06 build/r1/a.json build/r1/b.json build/r1/c.json build/r1/d.json
python3 tools/work_selection.py build/r1/group observe '总监逐图初读原文'
python3 tools/work_selection.py build/r1/group select 03 '选稿依据和灰盒待测问题'
```

1. 调度者分别转交 jobs 下四个独立消息。各作者只回一份匿名整房 JSON，调度者分别存为 a 至 d。视需要独立开美术探索，只给身份、尺度和体验。四案止于整房草图。渲染器派生空白背景上的轮廓、人物尺度、接缝、标注路线与三个机位。新交互写清空间后果，不能被矩形图准确表达的部分单列待验。
2. freeze 随机编号，先给总监 outline 中的无字图。初读先封存，再给 details 的路线、机位、首访、回访、补救与风险。禁止传作者、文件来源、创作方向。雷同可直接封存旧轮观察，按总监指定编号独立补稿，保留其他稿，在新目录重排编号再看。揭示后可以用 `revise 编号 原因` 退回深化，或 `reject 原因` 全退。每次新轮独立留档。
3. select 唯一入选稿。后续任务用 room 与 selection 绑定 group.json，只有 selected.json 进入制作包。落选稿归档，不作为例子回流。进正式实施前按[授权与阶段验收](../bible/room_authoring.md#接续与阶段验收)另核授权、当前草图指纹与总监结论。匿名试验记录单独不能放行正式房间。
4. 关卡深化与场景构图使用同一份空间。先对齐关键镜头中的地面、净空、视线、地标、可行动信号与危险轮廓，再按需分派机关、遭遇与表现。需要调整碰撞时由布局负责人统一改。灰盒只做入选案，按真实角色、能力与镜头探路，测最短绕过、失手恢复、反向和适用回访。合屏后复查同机位。总监据实际体验保留、返修或重选。
5. 先冻结供玩家看的版本，首遇独立封存，再将可定位的反馈送玩法、美术与技术分别核查。截图、录屏、真实输入、设备实测和用户认可分别注明。未实测的路线保留缺口。独立观察若与作者意图相反，先定位可见信号与实际后果，不能通过补发攻略消除问题。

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
