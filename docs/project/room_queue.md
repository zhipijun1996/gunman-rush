# 单房顺序队列

调度者在仓库根目录运行。单房、多房使用同一套选稿、空间封存和灰盒工具。队列只记录次序、当前房绑定和版本交接，不能生成审核意见、代签或批准美术。只把当前步骤需要的材料交给对应角色。队列目录与空间封存组分开，保留整个工作目录以便恢复。

下文为已授权单房任务的用法。风铃平原按 [M9 旅程](journey.md) 核授权和当前房。开发顺序由区域总监按可达状态、选择与节奏提出，玩家可有多种走法。以下 P11 仅作命令示例。先按[这段旅程的作用](dispatch.md#先决定这段旅程的作用)权衡投入和案数，再核合同与队列。房型与短职责不直接决定 kind、brief 或案数。

## 建队和恢复

```sh
python3 tools/work_room_queue.py build/m7-r1/queue init P11 --kind open --count 4
python3 tools/work_room_queue.py build/m7-r1/queue status
```

约定逐房等用户批准时，建队加 `--wait-user`，例如 `init --plan build/job/rooms.json --wait-user`。该开关随队列恢复。默认可按序完成各房灰盒再批量送审。

多房同要求可在 init 后依次写房号。不同要求用 `init --plan build/job/rooms.json`，传有序数组。每项包含 room、kind、count，非开放另含 brief。只在建队时读计划，之后从队列恢复。案数逐房按独立委托确定，常规采用现有 solo、duo、studio 对应的 1、2、4 案。多房不减案，开队后不能改单房预算。沿用原合同能产生的案数，避免为凑数加入使命。案数只约束交接，不规定创作内容。

| kind | 取材和核验 |
| --- | --- |
| open | 原生开放房常规为四案，count 填 4。只固定共同事实，开放问题可省略。不可设置 brief。实验按下文另办。 |
| experience | brief 摘自匿名材料「房间意图」中的体验方向。 |
| place | brief 摘自「硬职责」中须保真的场所要求。 |

[M8.5 开放双案](pair.md)单独用 `--kind open --count 2 --pair --wait-user`。职责留空，两人共享同版基础知识，仅一人多收一份可选的成熟事实。建队、投递、封存与双评按该实验执行，待审即停。常规 duo 和开放四案沿用各自流程。

[M8.6 基础实验](study.md)按专用流程做单稿，本轮只用已有成熟库。按实验约定送审后留在当前房，未获准不续作。其他房的规模和选材仍按各自委托决定。

可选的 2+1 评议按 [M8.7 三案](trio.md) 用 work_trio.py，或按 [M8.8 构思与工程分离](concepts.md) 用 work_concepts.py。后者三稿封存后才分派工程。两者用 work_rounds.py 办两轮独立推荐，不向常规队列传 count 3 或用 solo 代办封存。推荐不触发选定、换房或正式开工。P05 的 01 和 P19 的 02 灰盒已通过。美术授权见[当前交接](worklines/plains_m12/production.md)。

开放四案强调挑战时用 [体验对照](dispatch.md#开放四案的体验对照) 和 `init ... --contrast`，首访合同交给 `work_lenses.py`。其他常规委托带本房合同执行 `work_selection.py ... prepare`。需要按本轮计划发散时，在开放四案下用[独立材料](panel.md#按本轮计划发散)的 `--variety` 和 `--facts` 替换默认分包，不改变队列职责或预算。只发对应工具的原始匿名消息，独立作者不看队列、房号、别稿或别房材料。brief 只用于核对已有投递字段，禁止作为自由文案另行拼入消息。没有相应字段时先纠正来源合同。绑定时按同一合同的空间封存投影核验。工具无法确认实际发给作者的消息或人员真实身份，调度者保留真实派发和回执。

## 一房走完再换房

以下命令沿用上面的 P11 目录。示例路径指向本轮各角色实际交付的文件。

1. `work_spatial.py` 用同合同 `freeze P11 … --contract build/m7-r1/contract.json --counter`。在初读前执行 `python3 tools/work_room_queue.py build/m7-r1/queue bind build/m7-r1/group`。未启用独立主审、房号或案数不符均拒收。
2. 绑定后先核[亲审范围](dispatch.md#用户直接看初版)。仅亲审停在 outline，总监初读前交匿名原稿。若同时要求双评，按[四案](variety.md)或[开放双案](pair.md)步骤分人独立封存，两份交定后连同匿名原稿送审，停在评议。绑定、评议或用户看稿不触发二创或换房。`--wait-user` 管灰盒换房，不能代替这里的暂停。
3. 获授权进入常规选稿后，按[匿名流程](dispatch.md#整房与美术)独立新开初选总监，只发 work_isolate.py 用 `--director` 生成并核验的当步匿名材料。先锁定空间初读，再按案数与流程揭示首访目标、进程、条件含义、职责、意图与玩法，处理顾问意见与二创取舍。胜出后才对照短职责和邻接节奏。启动区域二创时，在新组布局前用相同 bind 命令绑定新目录。只接收承接当前封存组的区域组。多案关键创意取提炼记录 plan.core，单稿直选取 reason。总监结合造型与动作，写明要保留的玩家体验和空间关系。
4. 胜出后按[合流流程](dispatch.md#胜出稿合流)由独立 composition 提空间重组建议，主创在布局中回应，定稿后再施工。布局、可行性和真实动态灰盒走原空间组。每版 build 传 `--route 起点 … 终点`。队列 status 返回本版 fingerprint 和 core。首遇前由作者交 `delivery 报告.json`，含 fingerprint、core 原文、creators 身份数组、preserved 布尔值、notes 中的可核验依据。可与 `work_grey_gate.py` 的 submit 共用一份交付，后者仍须 traces 和 cast。遇到关键删减或替代，作者明确填 false，停止向下交接。由总监另交 `ruling 报告.json`，含 fingerprint、reviewer、decision（accept 或 rework）、notes。裁决者不能是作者，最终裁决由同一总监负责。创意取舍不能撤销硬职责。删改裁决为 rework 时，原空间组的 layout 或 build 可加 `--queue build/m7-r1/queue` 核验该版退回并重做，不得沿用旧裁决再次重建。
5. 走 `work_spatial.py` 的 first 和 review。首遇封存后独立进行美术、玩法、质量主审，涉及硬职责的房间同时在 `work_grey_gate.py` 完成 submit、独立 review。整图构图或局部造型失效，art_review 可独立判 rework。通过后再补[美术可实现性与接缝](grey_gate.md)的 production 报告。缺证停在 production_review，硬冲突或接缝来源变动退回 rework。未制邻房进 pending_interfaces，接通后两房补验。齐备后总监最后裁决。作者不得代审，各审核人分开。每版另派未主审过该房的质量主审，跨版或重启也须保持作者与审核人分离。质量主审复用 role 为 quality 的原生报告，判断整房体验并检查撇开亮点后的薄弱段。通过时必须如实记录实操 play 或原速 realtime、片段 segment、同路线 coverage 的 route、start_frame、end_frame、continuous_frames。亲自用真实 Godot 输入脚本走完全程须写明观察方式、日志和限制，不能据此声称人类手感。静帧、截段或工程测试不能代签整程。
6. 主审局部退回填 verdict 为 rework，整案退回另让 notes 以「整案退回」开头并说明依据。任何原生退回都阻断通过，不能由总监覆盖。整案退回在队列显示 rejected，重建、换布局、区域二创均不能解除。用 `restart 退回依据` 保留历史，在同一房新目录重新起稿和绑定。不得把同一批稿件重排交回。绑定时核对被否原稿和二创稿的正文摘要，单换落选稿不能解除否决。其余未被否决的创意仍可发展。改写文字掩盖原方案须由独审辨认。选稿淘汰、删改裁决拒绝或证据文件损坏时也可重启，须保留原封存记录。局部返工由原空间组记录真实退回后重新封存，旧版交付和全部审核不能沿用。
7. `status` 显示 await_user 后执行 `next`。该命令重验本房并归档指纹，切换至下一房或 complete。最新决定为 hold 时禁止换房。启用 `--wait-user` 后还须收到用户对本版明确批准。用户只批准灰盒时用 `work_grey_gate.py 空间组 user 报告.json` 记录该版 fingerprint、decision 为 approve_grey、真实消息定位 reference 和原话 quote。该决定不开放美术。用户明确批准本版进入美术时才用 approve_art。完成仅表示灰盒队列已交接。用 `receipt P11` 单独核验已交房间。用户明确授权前美术仍被阻止，正式开工另验 `work_grey_gate.py 空间组 art`。任何人不得代填用户批准。

### 用户看过灰盒后要求局部修改

用户明确要求修改、当前版已通过内部验收时，先将该版指纹、真实消息定位和原话以 `decision=hold` 登记。单纯暂停就等待，只有明确的修改委托才进入下列步骤。保留旧版房源快照、交付、报告和动态材料。以下路径仅作示例。

```sh
group=build/job/group
python3 tools/work_grey_gate.py "$group" user build/job/v2/user.json
python3 tools/work_spatial.py "$group" layout build/job/v2/layout.md build/job/v2/feasibility.md --queue build/job/queue
# 布局封存成功后再改房源，另存同版实机材料
python3 tools/work_spatial.py "$group" build v2 build/job/v2/room.zip build/job/v2/main.mp4 build/job/v2/panorama.png --route 入口 出口
```

`layout --queue` 先核当前绑定、本版原件、独审与最新用户决定，保留旧版指纹和反馈。若 `cast.source` 引用在用房源，提前改源会导致旧证据校验失败。新布局的 `build` 不带 `--queue`，不得跳过布局直接用 hold 重建。新版重新交付、首遇、独审与裁决，用户决定不跨版继承。

状态文件由单写者加锁并原子替换。中断后运行 status 续接，禁止手改封存文件。指纹与文件摘要只能校验材料一致性，不能判断新意、体验或是否如实报告删改，这些由独立审阅者核实。

## 回归检查

```sh
python3 -m unittest discover -s tests -p 'test_work_room_queue.py'
```
