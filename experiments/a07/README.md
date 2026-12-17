# 风铃平原 P07 · 风穿过驿闸

## A2 · 一轴双提

[直达录像](https://plains-a07.zhipijun1996.chatgpt.site/?view=film&v=F) · [碰锁折返与 E/F 对照](https://plains-a07.zhipijun1996.chatgpt.site/?view=return) · [同帧看升台前](https://plains-a07.zhipijun1996.chatgpt.site/?view=shots&t=1148&left=D&right=F) · [看扑击方向](https://plains-a07.zhipijun1996.chatgpt.site/?view=shots&t=538&left=D&right=F)

P07 隔离实验，正式游戏未替换。E 试过把上划文字放在低台上方。其首遇者第 916 步照做，924 步看到奖励才推测能搭升降台。用户要求非教学房优先让玩家自行发现。F 留下战斗调整，撤掉通关指令和泛用碰锁重试句，只在可操作时展示无字摇杆手势。生命、金币、波次照常保留。

- 跳兽蓄力时，用光点将攻击者与真实落点连起来。落地后收线。倒地的残影与投影同步淡去。
- 战斗闸松开后，东岸通路仍锁着。低台的轴轮、绳、风铃与东侧铜栓是一套装置。碰锁时回光沿绳传向铃。低台收到真正的上划确认后升起，铃摆、绞轮转、铜栓退、闸门升起。台面升至与东岸平齐，玩家可以直接走出去。
- 视觉只读取真实升程和已提交的遭遇状态。出口仍由原有通行条件控制。射击铃、空中擦过铃、直接越台都不会替代确认。原 F 碰锁会清空手指归属，持续按住方向时可能要松开再拨。下方 G 版本专门验证了这一问题。

### 试玩证据

两位独立 Agent 从不同的已知状态接手，在每批 Godot 输入后停时看末帧，未获解法。先记录猜测和行动，再对照反馈。[清场接手](a2/river.md)先试开枪，1381 步启动低台，1515 步进入 P08。[碰锁接手](a2/west.md)曾以为需要钥匙，1709 步启动，1890 步进入 P08。两次都读到了无字上划手势。不能据此推断所有人都会理解，也不能证明目标设备实时手感。

[预设路线回归](a2-results.json)与首遇分开。直达 1404 步，折返 1781 步。后者先照旧输入重现两次碰锁，再松杆折返。均只发一次 35 金，未改战斗与通行参数。按下方 A0、A1 方法先生成 D 主片和 D-pilot-sim，再执行下列命令。显示器、Godot 和 FFmpeg 要求与 A0 相同。

```bash
bash experiments/a07/retest.sh
for name in river west; do
    A07_INPUT="experiments/a07/a2/$name.json" bash experiments/a07/run.sh F sim "$name"
done
```

`retest.sh` 比对同版无渲染与实机、D 版完整直达及旧折返前缀。两份首遇输入另存，重放只验证输入与行动结果。新首遇另开 `bash experiments/a07/run.sh F live fresh`，在另一终端用 `A07_SESSION=F-fresh-live python3 -B experiments/a07/step.py` 接手。可用 `A7_LIVE_FROM` 跳过指定步号之前的冗余抽帧，仍保留每批输入的末帧。默认从第一步开始。

### G · 东岸折返返工

[总监交接](../../docs/project/worklines/autonomy/a2-handoff.md) · [F 玩法独审](a2/gamef.md) · [F 视觉独审](a2/lookf.md) · [G 首遇](a2/bay.md) · [G 定向独审](a2/checkg.md) · [G 回归数据](g-results.json)

[手机折返短片](https://plains-a07.zhipijun1996.chatgpt.site/?view=return)与[完整 G 录屏](https://plains-a07.zhipijun1996.chatgpt.site/recover.mp4)来自同一条输入。F 的亮点停在铃上，G 让光落在真实的台面中央。新的试玩者仍先射铃，看到光落到踏板后改变了走法，从第二次被拒处接手到出房用了七批输入。射铃本身没有开锁功能。

在 G 的 P07 隔离副本中，仅对东口未确认造成的退回，记住同一移动手指的真实左拖。不会重放向右的输入。原生触控组件仍掌管死区与摇杆。这个实验依赖它的内部触点表，正式接入前需由输入模块提供稳定接口。其他房间、装备和过门状态保持原样。

运行 `bash experiments/a07/regress_g.sh` 复现 G，随后运行 `python3 -B experiments/a07/check_turns.py`。前者需要上面的 F-detour-film。一次和二次碰锁路线的最后一次触锁到转身间均不松手，双撞的两次尝试之间有松手。旧输入第 1151 步反向曾被吞，G 当步开始左移。两次碰锁路线第 1209 步反向。两路均需在低台确认且只结算一次。

独审之后补测了遮罩过渡期间已经拖左并停住的情况。原版会丢掉这次拖动。补丁暂存原触点的反向事件，若过渡中已抬手则丢弃。录屏取自这次补丁前，新增回归对照两条原轨迹。尚未验证真人原速节奏、不同设备、失焦和多指切换。正式整房仍待验收。

### A1 历史对照

[任务地图](https://plains-a07.zhipijun1996.chatgpt.site/?view=map) · [D 实机录屏](https://plains-a07.zhipijun1996.chatgpt.site/?view=film&v=D) · [C 与 D 同帧比较](https://plains-a07.zhipijun1996.chatgpt.site/?view=shots&t=686&left=C&right=D) · [东口遮挡](https://plains-a07.zhipijun1996.chatgpt.site/east.jpg)

### D 融合候选

[创意总监](../../docs/project/worklines/autonomy/a1-handoff.md)建议继续试 D。保留 B 的受光和退色，缩小肩叶，倒地收翼。横冲保留前弧和双尾线，跳兽落地只留短痕。此次继续实验没有签收正式资产。A0 许可、对照和历史数据保留在下方。

[本次回归](a1-results.json)中，四版相同输入的 1404 步轨迹一致。D 锁场 755 步，中心固定，画幅 800 × 450。第 1160 步确认得到 35 金，第 1375 步进入 P08。录屏为脚本触控的 Godot 实机，23.4 秒，无声音。

独立首遇者按批次输入，在批次间停时看末帧，使用辅助瞄准。受伤两次，剩 3/5 生命，击败五只怪物后经过东台未确认。两次碰到东界被退回，上方提示重叠。第 1395 步停在 P07，0 金。独立美术审查只看抽帧。原速反应和手机性能仍待验证。

按下方流程生成 A、B、C 后继续运行。另开终端在 live 模式就绪后执行 `python3 -B experiments/a07/step.py` 查看当前帧，传入参数 `'[{"n":30,"x":1}]'` 前进半秒，传入 `'[]'` 结束。复现本次首遇时直接将 pilot.json 数组去掉开头的自动起始一步后整段传入，等末帧后结束。新首遇请另存输入并独立评估。

```bash
set -eu
a=experiments/a07
bash "$a/run.sh" D sim
bash "$a/run.sh" D film
python3 -B "$a/compare.py" --encode D
A07_INPUT="$a/pilot.json" bash "$a/run.sh" D sim pilot
bash "$a/run.sh" D live review &
pid=$!
python3 -B "$a/step.py" "$(python3 -c 'import json,sys;print(json.dumps(json.load(open(sys.argv[1]))[1:]))' "$a/pilot.json")"
python3 -B "$a/step.py" '[]'
wait "$pid"
python3 -B "$a/verify_d.py"
```

## A0 · 三版试验记录

[三个版本的实机录屏](https://plains-a07.zhipijun1996.chatgpt.site/?view=film&v=B) · [同帧实机图](https://plains-a07.zhipijun1996.chatgpt.site/?view=shots)

用户已认可[动态灰盒](../arena7/README.md)，本次[许可](permission.json)与[状态](gate.json)仅覆盖三版视觉试验。全部在隔离副本运行。原版房间、平原 142 图集、P06《晨潮》和已审的 P07 灰盒均保留。

## 同一场战斗

[构图方向](vision.md)沿用[晨潮基准](../../docs/bible/dawn_style.md)。重新画了[三层穗坡](vista/README.md)，近景从受重平台和真实碰撞读取台面，左右分别封住画框。飞虫、跃击体沿用正式图集。仅在 P07 演示期间收起触控按钮、地名与地图，保留 HUD、预警和确认反馈。战斗预警改为铜铃、落点扣和横冲线，三版相同。[镜头记录](camera.md)说明实体边界扩展与边缘招式的适配，所有版本共用。

| 版本 | 观察点 |
| --- | --- |
| A | 原怪物材质与动作，观察中台倒地轮廓与新预警是否混淆 |
| B | 按身体朝向、世界位置、时间和台面变化处理冷暖明暗、金属窄边、投影和死亡退色。属于局部着色，不是通用实时全场阴影 |
| C | 在 B 上用图集锚点追加程序绘制的叶耳、覆羽、翼片和垂落过渡，以真实动作与命中事件触发冲击、风痕和碎屑 |

## 复现

仓库根运行，使用已锁定 Godot、可写 build/a07、Linux X 显示器和 FFmpeg。缺少显示器时可在另一终端运行 `Xvfb :186 -screen 0 1400x850x24 -nolisten tcp` 并导出 DISPLAY=:186。装配脚本复用 V45 的测试宿主和已审主线触控输入。

```bash
set -eu
a=experiments/a07
bash "$a/run.sh" A sim
for edge in west east; do A07_INPUT="$a/$edge.json" bash "$a/run.sh" A sim "$edge"; done
for v in A B C; do
    bash "$a/run.sh" "$v" film
    python3 -B "$a/compare.py" --encode "$v"
done
python3 -B "$a/compare.py"
```

三段母片分别在 build/a07/{A,B,C}-show-film/run.mp4。每个目录 clip/ 内为 60 Hz 物理步偶数编号的原始 JPG。主片使用每秒 30 帧、1280 × 720、无声音。可另用 `A7_KEYS=338,442,686,860 bash experiments/a07/run.sh C keys` 快速出 PNG。构建产物和本地存档不进入 Git。

核对 source.sha、房源、输入与全程逐步事件。沿用 arena7 的轨迹读取，仅归一化进程分配的角色投射物编号。正式实机和无绘制模拟必须一致。镜头断言仅用于本房；超出一屏的战场可以另定跟随。每条路径的实测范围分开记录。程序化触控输入不验证真人反应、设备帧率或盲操手感。

[同版回归结果](results.json)记录轨迹、封场范围与三段原片摘要。设计取舍与审核范围见[总监裁决](verdict.md)。
