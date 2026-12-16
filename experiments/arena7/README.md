# P07 驿路交战段 · 同场封闭连战

[手机实机](https://clock-arena07.zhipijun1996.chatgpt.site/?view=film) · [整房三态](https://clock-arena07.zhipijun1996.chatgpt.site/?view=atlas) · [实际镜头](https://clock-arena07.zhipijun1996.chatgpt.site/?view=camera) · [总监裁决](verdict.md)

**停在动态灰盒，等用户本人审核。** 本目录由 V45 副本运行，未替换 production、P06《晨潮》或上次 P07《晒帆坳》。正式角色、基础敌人形体与触控界面沿用 V45，技术色块和线条用于辨认实体和预警。治疗按钮为避让战场调整了位置。未制作本房正式美术。

## 这次选择了什么

1. [匿名任务](study/mission.md)给出同场封闭连战等职责。四位作者分别交付 [01](study/01.svg)、[02](study/02.svg)、[03](study/03.svg)、[04](study/04.svg)。总监先[盲看轮廓](study/observe.txt)，揭示行动后参考[玩法](study/play.md)和[空间](study/space.md)独评，做出[取舍](study/distill.json)。原作者交回[二创](study/revision.svg)，[总监对照裁决](study/decision.txt)后才搭建。
2. [区域合流](study/direction.md)后查[本区复用](study/uses.json)与[库内行为](study/library.md)。[布局](layout.md)以平直两岸和一座可下沉的中台组织战斗。首波一只跳兽给飞虫开路，下沉后的危险也能成为玩家的避让空间。次波换边，近身多一只追踪落点的跳兽。波间保持封场。[攻防试作](flock.md)记录如何打破原地无伤与处理卡板。[载台](plates.md)保留实体承重和升降检测。
3. [主片](show.md)是编排好的触控输入。两岸和双闸在战时同屏，胜后交还探索镜头。第二局见[独立实走](study/live.md)，分批操作，辅助选向。[边界用例](probes.md)另测落败、重入和奖励持久化。测试夹具 plates/edge.gd 未参与两段影片。
4. [覆盖范围](study/coverage.json)、[八项职责复核](study/duty.json)、[灰盒状态](study/gate.json)与[用户暂停依据](study/hold.json)均对应同一版。守角换血仍可行，落点框和倒地轮廓叠合，越过确认台碰锁时提示遮挡和回退时机待修。手机审阅页只提供录像与截图。

## 重跑

先按[运行准备](runtime.md)建立隔离副本。以下在仓库根运行。全景输入分别截至物理步 299、689、1239。录像由每隔一个物理步捕获的图像顺序编码，60 Hz 模拟、30 fps、无声音。

```bash
set -e
e=experiments/arena7
for name in show wall low; do bash "$e/run.sh" sim "$name"; done
A7_ROUTE="$e/study/live-inputs.json" bash "$e/run.sh" sim independent
python3 -B "$e/verify.py"
for name in round1 round2 finish; do
    A7_ROUTE="build/arena7/$name.json" bash "$e/run.sh" atlas "$name"
done
bash "$e/run.sh" film show
python3 -B "$e/encode.py" show --compare
A7_ROUTE="$e/study/live-inputs.json" bash "$e/run.sh" film independent
python3 -B "$e/encode.py" independent --compare
bash "$e/boundary.sh" win
bash "$e/boundary.sh" death
```

输出在 build/arena7 下各自的 *-atlas/atlas.png、*-film/run.mp4 与 boundary 子目录。verify.py 的时间和坐标只用于本稿回归。encode.py 对齐每步轨迹，仅归一化跨进程产生的角色投射物实例编号。另可用 `A7_ROUTE=experiments/arena7/study/flockjam3.json bash experiments/arena7/run.sh sim replayjam` 核对回升脱困，其他对照输入同理。

## 接续

本机封存组为 build/gr7/final，先执行 `python3 tools/work_grey_gate.py build/gr7/final status`。当前 user 为 hold，art 为 blocked。[验收流程](../../docs/project/grey_gate.md)要求本人明确同意后才开放美术。study 中保留决策、执行输入和版本索引，原始日志及媒体留在构建产物。缺少原组或版本有变时，重新取证、封存与复审，不能将状态摘要当作授权。
