# 开放整房创作与独立双评

本页保留开放四案流程。[M8.5 空职责双案](pair.md)另走专用流程。已确定需要四案时，按[首稿派工](dispatch.md#整房与美术)和[匿名投递](panel.md)执行。常规小改、已有方向深化和用户只看首稿的流程不额外增加双评。要求等用户审核时，封存两个独立意见即停。两人无需一致，不自动进入选稿、二创或制作。

## 先看区域，再分开发散

同区沿用区域总监。按本次委托看已知走法、邻接和有依据的实际体验。风铃平原可用 `python3 tools/m8/pulse.py` 看区域，用 `--room P05` 看相邻范围。起稿前先看不同来向的玩家学会了什么、可能错过什么、哪些判断还值得巩固或发展。结合已有体验看节奏，不以题材、数量、面积或物种判断重复。允许有意呼应、熟练通行和留白。明确排除同房旧稿时，隔离旧材料、旧结论及看过它们的创作会话。

区域总监先写给自己看的 intent.md，记录期待、可能重复之处及可推翻的依据。另出匿名 plan.json，只有气质和本轮可放下的问题。调度检查有没有把具体解法塞进题目。旧库存与提案不随包发给作者。world 在 contract.json 写首访，在同目录 public.json 单列必须保留的匿名事实。核对真实来向、资源、奖励与状态，和创作设想分开。补漏时从出处修正、重发同版，避免私下补充。

## 让作者从不同位置起步

这是可选的四案工具。沿用原生开放房的 `--kind open --count 4 --contrast --wait-user` 队列与实际运动条件。首稿视野、首访、游戏身份、直达与探索目标保持一致。区域气质写成可以感受到的短句，保留当地的空间与表现特点。每人仅一条自选启发，允许为空。按此次风险取所需的少量知识，free 不附专业提示，space 取空间尺度，action 取控制，world 取环境状态。允许重复取用或全部留空。作者可以使用自己没被提醒的能力或提出新机制。评议不按有没有沿用问题评分。

约定每批一个全新 build 子目录，含 contract.json、intent.md 和 plan.json。计划结构为 `{"climate":"…","lanes":[{"focus":"free","question":""},{"focus":"space","question":""},{"focus":"action","question":""},{"focus":"world","question":""}]}`。可选 public.json 仅含 `{"共同事实":"…"}`。工具核结构、已知编号与来源，调度另核语义、开放程度与匿名性。只有准备员和调度接触派发清单。

```bash
b=build/example
python3 tools/work_mission.py plan "$b/contract.json" --room "$room"
python3 tools/work_room_queue.py "$b/queue" init "$room" --kind open --count 4 --contrast --wait-user
python3 tools/work_lenses.py "$b/jobs" "$room" "$b/contract.json" --variety "$b/plan.json" --facts "$b/public.json"
# 每人只交个人目录内的三件。这里示例一人，其余三人另建目录。
python3 tools/work_isolate.py prepare "$b/jobs/0.json" "$b/desk-a"
python3 tools/work_isolate.py verify "$b/jobs/0.json" "$b/desk-a"
```

每人用新的独立会话，`fork_turns="none"`。摘要变更、目录混入材料或错发时，从受影响环节重发。只交匿名任务和相互独立的写入位置，附加指令保持等价。四案都交齐再复验。由调度保管署名对应，不让评议者看到。按[匿名封存流程](dispatch.md#整房与美术)用原合同 freeze --counter、bind。此时可导出原稿。若仅要求用户先审，此处暂停。

## 同版双评

当用户同时要原稿与独立评议时，走以下分支。单房总监是新会话，只收匿名空间初读，记录实际去向、兴趣和疑点，先交 first.json。区域总监延续规划会话，独立比较前后走法、回访、区域气质和体验价值。两人不能兼任作者。若需要换人，仅移交同版必要的区域事实与已发生的玩家经历。不得把同房旧设计作为对照交给起稿或评议者。

```bash
g="$b/group"
python3 tools/work_isolate.py prepare "$g" "$b/initial" --director
python3 tools/work_isolate.py verify "$g" "$b/initial" --director
# first.json 用 01 到 04 作键，每项为独立的中文字符串
python3 tools/work_selection.py "$g" observe "$(cat "$b/first.json")"
# 参数按单房总监、区域总监、四位作者的实际独立会话名传入
python3 tools/work_dual.py "$b" prepare "$room_actor" "$region_actor" "$a" "$c" "$d" "$e"
# 分别交 room/ 和 region/ 三件，收回各自的 room.json 与 region.json
python3 tools/work_dual.py "$b" seal room "$room_actor"
python3 tools/work_dual.py "$b" seal region "$region_actor"
python3 tools/work_dual.py "$b" verify
```

各人先看每稿独立是否成立。用普通走法和最省力的合法走法追踪整程，玩法房看局势怎样改变动作、反制后能否接续，也查亮点之外的质量。说明本房给旅程带来的价值，单房总监不补猜邻接，区域总监对照前后学习与体验。指出哪些具体行动和后果会推翻判断。再比较各稿，给出相对建议，允许全退。熟悉的手段同样能兑现职责。

评议包使用相同编号、图文和共同事实，各自保留本职问题。两人不看对方的材料、判断、身份、任何顾问意见或署名映射。区域总监知道自己拟的开放问题，未获随机编号对应关系。评议均含 readings（与 first 同结构）、preference（可无偏好或全退）、reason 与 risk（三项均为文字）。可同意、不同意或保留疑问。分别封存，调度只核状态。verify 齐备前不得预读、转发、合稿或先给出倾向。封存检测的是材料、版本与登记身份，不能证明外部人员真实身份，亦无文件系统权限隔离。

双评工具不选稿、不调用 advise、distill 或制作命令。要求用户审核时保持在 revealed。授权继续时另按[常规流程](dispatch.md#总监提炼与二次创作)核验顾问和总监职责，不拿本次双评冒充顾问、实机或用户决定。

## 看实验结果

仅在获准复盘时，双评都封存后另开独立区域复核。按玩家要做的关键决定、改变的后果、普通走法和反向经历比较匿名稿，之后才对照历史。观察哪些选择只换了外观，哪些沿用了熟悉规则却产生了新判断。检查每张稿的非核心空间、实际镜头下的压力、绕过和折返。留下能推翻意见的具体路线。只有同房一轮时，报告差异、限制和待复测项，避免归因、数量配额与永久禁令。只有经核实的实际变化进入区域记录，纸面评议单独归档。
