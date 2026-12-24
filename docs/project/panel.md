# 独立材料与总监复评

先按[旅程与比较价值](dispatch.md#先决定这段旅程的作用)决定规模。常规单稿、双案走原匿名流程。[M8.5 开放双案](pair.md)另用专用包，职责留空，共享基础知识，只给一人额外的可选成熟事实。[M8.6 基础实验](study.md)只在本轮用已有成熟库做单稿。[M8.7 三案](trio.md)或 [M8.8 分案试作](concepts.md)按需采用 2+1。以上实验均不套用下列四案分发。

## 新房的四份材料

每次只做一房。跨房检验创作稳定性时，新开无历史的准备员，只交本次首访合同和工具入口。调度保管编号、来源与用户反馈。区域连续性由总监在合流时恢复。准备员和四位作者均使用 `fork_turns="none"`。创作与评议分人。

依据已确认的区域事实，在 `work_ideation.HABITATS` 按区维护简短、匿名的自然气质。缺资料时留空，不指定物件，不从房名或旧稿推断。区分自然现象和已实现的物理规则。开放四案共享角色尺度、镜头、动作、游戏能力、进度和整房挑战目标。沿用[整房流程](dispatch.md#开放四案的体验对照)的队列与封存。下面仅适用于已选开放四案的任务，其他规模沿用原流程。若要两常规两探索，在派包时用下列命令替换默认的 work_lenses 命令。

```sh
# 本例 build/round/contract.json 为 {"entry":"d013","goal":"d012","stage":"早期","abilities":[]}
python3 tools/work_lenses.py --two-plus-two build/round/jobs P11 build/round/contract.json
# 下列为其中一人。其余三人各取一个剩余编号，独立使用新目录。
python3 tools/work_isolate.py prepare build/round/jobs/0.json build/round/desk-k
python3 tools/work_isolate.py verify build/round/jobs/0.json build/round/desk-k
```

上述可选模式中，一人自由起稿，一人从局面变化出发，另两人分别尝试重新理解空间和介入正在发生的事件。问题可放弃。不给往轮成功范例、候选间的相对定位或要求避开某种解法。若采用自拟问题，沿用 `--questions`，先逐条排查是否暗示旧案。历史问题、旧包和原始房档均不转发。四人都要沿真实视野把整个房间玩通。

### 按本轮计划发散

需要不同切入点时，由同区区域总监另交私下计划。对照已确认的近期体验，找出值得再问的问题。相似动作可以有不同意义，历史偏好和失手不转成禁令。切入点按本房需要决定，提问可以留空。主调度核对共同事实、个人材料和匿名性，不靠增删硬条件制造差异。

```sh
python3 tools/work_lenses.py build/round/jobs P05 build/round/contract.json --variety build/round/plan.json --facts build/round/public.json
```

此命令替换上面的分包命令，独立目录准备与验证照旧。plan.json 中 climate 是匿名气质，lanes 按本轮每人一项，每项 focus 可取 free、space、action 或 world，question 是可放下的开放问题。合同同级 public.json 只含「共同事实」这一项匿名文本。与合同逐项核对，避免身份、历史、评价和解法暗示。不把整份计划、对应关系、原始事实文件或其他人的补充内容发给作者。实际投递与隔离检查见[发散与双评](variety.md)。

### 核对投递

核验后只交各自目录的 brief.json、flow.md、SKILL.md，另给空白输出位置。调度留存外置摘要，收稿时再 verify。比对发现材料多出、变动或串包就重新派发。校验能证明发了哪些文件。共享工作区没有系统级读隔离，不能据此声称作者绝对没看过其他内容。旧案相似度留到封稿后再看，比较普通走法、玩家决定和前后因果，不能单凭相似题材推断复用。验证跨房创意需要不同房间的新作和盲评。

## 独立双评

用户只亲审时按[原流程](dispatch.md#用户直接看初版)先停。用户明确同时要看原稿与双评时，保留同版匿名图文、编号和各自回执。延续本轮区域总监，由其结合已确认的前后体验判断。单房总监另用 `fork_turns="none"` 新开，只按匿名材料判断本房。两人都不兼任作者或顾问。旧版作品、作者映射、其他人的倾向与评价不随包。单房总监不收区域资料与发散计划。

[M8.7 两轮](trio.md#只评两轮)的候选材料仅限首轮无字整房图，双方封存后再补同版实走与新增机制的简短触发及结果。两轮各自逐案留原话、推荐与理由。维持或改变判断都说明实走依据。模拟不能作盲玩证据。

[M8.8](concepts.md#两轮独立推荐) 同样只评两轮。静评可另交 probe，按编号写具体试玩疑问。双方封存后用 probes 仅向独立录制者交脱敏问题。补证并入动态画面，除新增规则外不发文字，不发自评。两人看空间是否趋同、哪一步真正改变了行动，允许合理重复。未测直说。

其他实验按[四案](variety.md)、[开放双案](pair.md)或[基础实验](study.md)分别投递、收取和封存，先交者的判断不向后交者透露。两位总监各自先看同版无解说的整图和动作演示，记下自己想往哪走、哪里想试、哪里看不懂，再读玩法规则，说明判断有何变化。仅有静稿时明确哪些动作和感受仍靠推演，文字不能证明好玩。

各自在本职范围内判断每稿单独是否值得做、对旅程有何价值，给出能推翻判断的具体走法。多案才谈相对取舍。允许无偏好或全退。两人各自交定后才能对照，保留各自依据和分歧。将两位总监各轮原话和同编号匿名原稿一起送用户，停在评议。继续选稿另需授权。

## 同房六案

仅在用户重新授权总监评审时使用。两轮须是同一房间和首访条件的四案原始封存，各保留两份原样对照。合并到新的复评目录，校验图文后只保留六份，重新随机编号。此入口不改变首轮人数、原队列或用户验收状态。按[匿名流程](dispatch.md#整房与美术)给同一总监分步投递，每步换用与 group 同级的新目录。只交核验后的三个文件，推进状态前再次 verify。

```sh
group=build/review/group
python3 tools/work_panel.py "$group" build/m7-r3/group build/m7-r4/group
# 独立新开单房总监，只给匿名空间图文、共同空间与动作、来向和已有能力。按 01 至 06 记录。
folder=build/review/desk-a
python3 tools/work_isolate.py prepare "$group" "$folder" --director
python3 tools/work_isolate.py verify "$group" "$folder" --director
python3 tools/work_selection.py "$group" observe "$(cat build/review/first.json)"
python3 tools/work_spatial.py "$group" expose
# 重取本轮匿名包，揭示首访目标、进程、条件含义、职责、必要意图和玩法。总监先独立判断。
# 两名新顾问分别只收 composition 或 challenge。
folder=build/review/desk-b
python3 tools/work_isolate.py prepare "$group" "$folder" --director
python3 tools/work_isolate.py verify "$group" "$folder" --director
python3 tools/work_spatial.py "$group" independent build/review/first.json build/review/independent.json
python3 tools/work_spatial.py "$group" advise build/review/space.json build/review/play.json
# 此时才交两份脱敏意见。可全退，入选时先提炼。
python3 tools/work_selection.py "$group" distill build/review/plan.json
python3 tools/work_spatial.py "$group" rework build/review/studio/revision.md
folder=build/review/desk-c
python3 tools/work_isolate.py prepare "$group" "$folder" --director
python3 tools/work_isolate.py verify "$group" "$folder" --director
python3 tools/work_selection.py "$group" decide "$version" "$reason"
python3 tools/work_spatial.py "$group" status
```

independent.json 含 readings、base、reason，分别为六项判断、暂选编号或 reject、理由。两份顾问意见各按初读格式。调度保留 origins、批次和往轮评价。总监先解释自己可能看错哪里，再决定采纳或反驳哪些意见、为何放弃最强替代。允许坚持初判。plan.json 含 base、core、findings（六项取舍）、brief。只将脱敏后的作者委托和本人原稿交原作者，保留原版，另交同名 md 和 svg。由同一总监比较玩家行动和代价，给出 original 或 revision 及可被实机推翻的依据。全退用 reject 加理由。复评到创意裁决为止。胜出后进入区域合流才对照本房短职责与邻接节奏，后续制作另走授权与实机验收。
