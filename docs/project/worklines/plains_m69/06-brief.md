# 首轮匿名投放

调度和总监使用本页。作者只收分给自己的 `message`、独立任务名和中性写入位置，按 `fork_turns=none` 新开。房号、合同、整张图、原档、派工计划和本页均不随包发出。先确认是否授权起稿，已经认可的房间沿用既有结论。

## 从正式入口准备

在仓库根执行。以下演示开局、开放留白和允许质疑的体验提议。每轮用新目录，示例不代表再次派工或实际首访顺序。

```bash
mkdir -p build/m69
run=$(mktemp -d build/m69/visit.XXXXXXXX)
printf '%s\n' '{"entry":"start","goal":"d001","abilities":[]}' >"$run/start.json"
printf '%s\n' '{"entry":"d004","goal":"d005","abilities":[]}' >"$run/open.json"
printf '%s\n' '{"entry":"d002","goal":"d003","abilities":[]}' >"$run/idea.json"
python3 tools/work_selection.py "$run/a" prepare P01 "$run/start.json"
python3 tools/work_selection.py "$run/b" prepare P05 "$run/open.json"
python3 tools/work_selection.py "$run/c" prepare P03 "$run/idea.json"
```

- 仅 P01 房内出生可用 `entry=start`，此时没有额外能力。其他来向照常用真实接口。单口房同口折返。剧情状态、此前经历和全程可达性由总监核对，工具只排除局部能力、分区与方向矛盾。
- P01 至 P22 自动使用 V45。作者收到房内相对坐标的逐点闭合轮廓、包围盒、门段、匿名通行条件、角色与视野。轮廓限定空间，实际地面与碰撞由作者设计。发现记录不另加实体锁，单侧初开后双向通行。
- 默认只把审过的 `hard` 与现有遭遇职责合并。仅有 `soft` 时也保留这条可替换意图。开放房默认只发必要条件和交付协议，四份同文，不加系统举例与切入点。显式 `mission` 仍按[职业协议](../../dispatch.md)决定起稿数、问题和短意图，替换默认软意图，不能撤销硬职责。调度预查用 `python3 tools/work_mission.py plan "$run/idea.json" --room P03`。
- 后续用同一合同执行 `work_spatial.py … freeze … --contract …`。总监初读只拿匿名图和空间段。顾问揭示时恢复对应事实，二创保留同一职责与意图。新批次校验匿名几何与该房核准的分类、硬职责和短意图指纹，旧封存按原字段校验。跨阶段仍由调度确认准备至封存期间合同、源和文字同版。

## 合流复核

V45 的门和能力、交互与奖励条件优先。首轮不带旧机关、角色名、旧布景、审计意见或具体奖励标识。选案后核正式 sites、胜利与领取的独立写入、剧情、首次结算、死亡重试、旧档和回访。P01 核对实际拾枪前后的输入与反冲。P07 核对封场、换波、清场后主动确认与出口。探索支路分别核发现、可走与可领取。区域提案与投放样例不构成实机验证。

[灰盒验收](../../grey_gate.md)按 `work_grey_gate.py … status` 的每一项硬职责核证。新封存的 P07 须覆盖原八项遭遇职责与新增的战前撤回、基础动作等要求。新 P06 有通行和回认职责，也要独立复核。旧案按当时封存的规则验收。无硬职责的 P05 走常规流程。开放只表示没有预填体验，仍须核实房内已定的硬职责。

非战斗房的 `cast` 可以填承载职责的动作或实体。例如 `name` 写上行落脚面，`source` 指向同版地形或移动实现快照，`behavior` 说明首次通行、攀爬与回程跳落的关系，另交同版实走记录。不需要为交表添加敌人。

对照锁包和绑定房源，P01 至 P20 的包围盒和门段一致，内部碰撞仍需实测。以下两房旧绑定都是局部战场，首轮略去其入场中心，保留锁包轮廓、真实门段和战斗约束。

| 房间 | 对照结果 | 合流验证 |
| --- | --- | --- |
| P21 | V45 全房 2000×725，绑定范围为 [600,125,800,450]。d400 顶口为 x=75–425、y=0，旧段 x=600–950、y=125。d401 右口为 x=2000、y=325–725，旧段 x=1400、y=175–575。 | 规划战场从 [500,75] 起，1000×500，战时显示 1000×596，视野约 1067×600。仅战中固定单屏，校准全弧线、上方弱点和平底，复测两端过渡、战前退出与战后放行。 |
| P22 | V45 全房 3000×1700，绑定范围为 [0,1250,800,450]。原 site 使用 `windkeeper`，锁包要求 `windkeeper_storm`。 | 2250×1275 是战场预留，旧战场 1120×600 仅作参考。校准战时固定镜头与三块同宽等距的实体平台，实测末段全地面危险、胜后收回、独立领奖、休息区安全、短重试和原口返回。 |

## 改稿与复验

`tools/m69/brief.py` 按房校验 `rooms.json` 中的分类、硬职责和短意图。审计与自由度不进入指纹或消息。变更前三项时，总监和调度先核对中性措辞、正式约束及匿名性，再更新该房 `REVIEWED`。项目代码中的指纹用于发现误改，不能替代独审。维护者可用下列命令查看待核项目和对应指纹。

```bash
PYTHONPATH=tools python3 - <<'PY'
from m69 import brief
import json
for key, row in brief.clauses(json.loads(brief.CARDS.read_text())).items():
    value = brief.fingerprint(row)
    if value != brief.REVIEWED[key]:
        print(key, row, value)
PY
PYTHONPATH=tests:tools python3 -m unittest test_work_plains test_work_room test_work_ideation test_work_mission test_work_duty test_dispatch_selection test_work_spatial test_work_grey_gate
```

测试从标准命令逐房准备 22 份合同，核 88 条消息，并覆盖误投拒绝、旧流程、他区隔离、封存后空间变化和纯软意图传递。测试合同仅用于验证投放，不代表玩家已取得对应剧情状态。
