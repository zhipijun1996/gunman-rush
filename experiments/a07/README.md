# 风铃平原 P07 · 风穿过驿闸

[任务地图](https://plains-a07.zhipijun1996.chatgpt.site/?view=map) · [D 实机录屏](https://plains-a07.zhipijun1996.chatgpt.site/?view=film&v=D) · [C 与 D 同帧比较](https://plains-a07.zhipijun1996.chatgpt.site/?view=shots&t=686&left=C&right=D) · [东口遮挡](https://plains-a07.zhipijun1996.chatgpt.site/east.jpg)

## A1 · D 融合候选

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
