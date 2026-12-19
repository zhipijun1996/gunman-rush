# 开放玩法房的双案对照

供[调度](dispatch.md#先决定这段旅程的作用)在确有比较价值时选用。此工具适用于风铃平原已有世界接口、首稿职责留空的玩法房。当前授权到两案与评议为止。常规单稿、已有方向的双案和[开放四案](variety.md)照各自流程走。

## 起稿前

区域总监用 `python3 tools/m8/pulse.py --room P05 --journey` 查看不同来向，另查整区记录。保留绕行与重访次序。提案描述、确有实现、玩家可能学过与玩家实走掌握是不同证据。缺记录处留空。来源发生变动时先核实，勿沿用过期判断。区域总监在 intent.md 说明为何值得比较，沿途可能学会或错过什么，在哪里重复会有价值，哪些压力和辨向需要连走才能判断。拟给作者的自然气质只留一行 climate.txt。避免把同房历史、邻房做法和区域构思塞给作者。必要时换区内新会话接手，只交区域事实。

world 角色写 contract.json 与 public.json。合同按锁包核接口与首访，mission 用 primary 为 play、mode 为 duo，history 留空。公共补充格式为 `{"共同事实":"…"}`，只含必要的匿名状态和接口要求。制作同伴先检查有没有遗漏硬事实或暗指解法。意向和专业来源留在投递目录外。

作者共用运动、视野、战斗、环境与探索知识。工具随机给一人多一份[有出处的成熟行为](worklines/plains_m8/repertoire.md)，只投递行为短句。没有使用配额，两人都能复用、改造或创造。新增资料由相应专业核实区域许可、当前实现和待验证边界，更新清单的 fact、source 及专业说明。工具核实路径和摘要，行为准确性仍需人审。成熟事实描述单项能力，适配本房后才能断言联动成立。

## 同版投递

每次独立使用尚无任务记录的目录。以下用 P05 示意，目录里的四份输入为本轮新建。一个桌面只交给一个全新会话，使用 `fork_turns="none"`。名字、额外消息和交付指引保持中性与对等。先核对两个材料目录各自只有 brief.json、flow.md、SKILL.md。独立作者各自交完整 room.md、room.svg，按首访常规视野核对实际能看见和做出的事。无须互相参照。

```bash
b=build/example
python3 tools/work_mission.py plan "$b/contract.json" --room P05
python3 tools/work_room_queue.py "$b/queue" init P05 --kind open --count 2 --pair --wait-user
python3 tools/work_pair.py "$b" P05
for i in 0 1
do
  python3 tools/work_isolate.py prepare "$b/jobs/$i.json" "$b/desk-$i"
  python3 tools/work_isolate.py verify "$b/jobs/$i.json" "$b/desk-$i"
done
```

收齐后再次逐桌 verify。作者明细与匿名编号映射由调度保管。图文不符、揭露身份或格式不合时由原作者处理，保留阶段边界。只要求首稿时按[亲审](dispatch.md#用户直接看初版)停在 outline。

```bash
g="$b/group"
python3 tools/work_spatial.py "$g" freeze P05 "$b/a/room.md" "$b/b/room.md" --contract "$b/contract.json" --counter
python3 tools/work_room_queue.py "$b/queue" bind "$g"
python3 tools/work_draft_reader.py "$g" "$b/export"
python3 tools/work_isolate.py prepare "$g" "$b/initial" --director
python3 tools/work_isolate.py verify "$g" "$b/initial" --director
```

## 双评与停止位置

单房总监用独立新会话看 initial 中的空间材料及无额外标注的同版图，先记录看到了什么、想去哪和疑问。first.json 用 01、02 作键，各交一段原话。区域总监沿用规划会话。两人各自只看自己的评议包和各自先前获准的材料。登记四个不同会话，切勿用一个人代填多份意见。

```bash
python3 tools/work_selection.py "$g" observe "$(cat "$b/first.json")"
python3 tools/work_dual.py "$b" prepare "$room_actor" "$region_actor" "$author_a" "$author_b"
# 两人分收 room/ 和 region/，在同级分别交回 room.json、region.json。谁先交先单独封存谁。
python3 tools/work_dual.py "$b" seal room "$room_actor"
python3 tools/work_dual.py "$b" seal region "$region_actor"
python3 tools/work_dual.py "$b" verify
python3 tools/work_room_queue.py "$b/queue" status
```

两位总监各自交 readings（逐案观察）、verdicts（逐案独立质量判断与理由），均按 first 的键值格式。另交 preference、reason、risk 三段文字。先判断各自能否成立，再说个人倾向、依据与能推翻意见的走法。不按新机制数量、受伤次数或题材差异评分。允许两稿均成立、均退回、无偏好或判断不同。

verify 通过后方可合看意见、揭晓附加资料对应的匿名编号。对照直行、绕行与回访时玩家实际面对的威胁、选择和反制后果。熟悉规则在新空间内可以很有价值。每种条件一稿，无法证明哪种派工长期更好。隔离依靠独立会话和最小材料，摘要验证不提供系统级访问控制。纸面评议不写入实走记录。

用户要先审时队列停在 revealed，双评工具不自动选稿。等授权再转入顾问、提炼、二创和制作。双评不代替顾问、实机或用户审批。
