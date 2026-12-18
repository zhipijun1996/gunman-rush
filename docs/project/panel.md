# 独立材料与总监复评

## 新房的四份材料

每次只做一房。跨房检验创作稳定性时，新开无历史的准备员，只交本次首访合同和工具入口。调度保管编号、来源与用户反馈。区域连续性由总监在合流时恢复。准备员和四位作者均使用 `fork_turns="none"`。创作与评议分人。

依据已确认的区域事实，在 `work_ideation.HABITATS` 按区维护简短、匿名的自然气质。缺资料时留空，不指定物件，不从房名或旧稿推断。区分自然现象和已实现的物理规则。开放四案共享角色尺度、镜头、动作、游戏能力、进度和整房挑战目标。沿用[整房流程](dispatch.md#开放四案的体验对照)的队列与封存。若要两常规两探索，在派包时用下列命令替换默认的 work_lenses 命令。

```sh
# 本例 build/round/contract.json 为 {"entry":"d013","goal":"d012","stage":"早期","abilities":[]}
python3 tools/work_lenses.py --two-plus-two build/round/jobs P11 build/round/contract.json
# 下列为其中一人。其余三人各取一个剩余编号，独立使用新目录。
python3 tools/work_isolate.py prepare build/round/jobs/0.json build/round/desk-k
python3 tools/work_isolate.py verify build/round/jobs/0.json build/round/desk-k
```

一人自由起稿，一人从局面变化出发，另两人分别尝试重新理解空间和介入正在发生的事件。问题可放弃。不给往轮成功范例、候选间的相对定位或要求避开某种解法。若采用自拟问题，沿用 `--questions`，先逐条排查是否暗示旧案。历史问题、旧包和原始房档均不转发。四人都要沿真实视野把整个房间玩通。

核验后只交各自目录的 brief.json、flow.md、SKILL.md，另给空白输出位置。调度留存外置摘要，收稿时再 verify。比对发现材料多出、变动或串包就重新派发。校验能证明发了哪些文件。共享工作区没有系统级读隔离，不能据此声称作者绝对没看过其他内容。旧案相似度留到封稿后再看，比较普通走法、玩家决定和前后因果，不能单凭相似题材推断复用。验证跨房创意需要不同房间的新作和盲评。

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
