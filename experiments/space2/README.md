# 双弧追珠 · P06 第五阶段

这是可直接运行的隔离实验。地图、机关和收集物仅在本场景生效，未接入世界接缝、正式美术、音效、经济或存档。地形和碰撞以 [layout.json](layout.json) 为准。角色来自 production，沿用正式移动、反冲、附墙、钩索与输入，临时形象和界面使用 art0。房间 2950 × 1700，镜头 800 × 450，角色 24 × 36。

## 首访与回看

从底口空手进来。先自由走，再看各条录像。观察第一眼想去哪，错过动作时下一步是否仍在视野内，以及从另一侧回来能否认出刚才的地形。入口切换、能力切换、出口判定仅供单房测试。1 底、2 右、3 顶、4 左。数字键换入口时保留本局变化，Tab 切换能力，R 重试清空。右口可直接到达，顶口需攀墙，左闩需用钩索。小壳挡路、能踩、会落进凹槽，无伤害。两侧大壳滚入中央后会留下新的踏脚面，右边的板断后可从下面穿过。

先按仓库配置准备锁定的 Godot 及资源。以下命令在仓库根目录运行，stage 仅首次执行，复制到 build/space2/project 并链接两个实验目录。生产版本变化后请移开旧副本再 stage。

```bash
bash experiments/space2/run.sh stage
bash experiments/space2/run.sh play
```

## 地面与动作

默认行走、起跳及站立面为水平面。台地高差用大块分层、错位单向台和破板后的穿越来处理。滚壳在台沿下坠，停靠后提供水平接触面。上下壳体的背面、天花和背景可以倾斜。单独运行 `python3 experiments/space2/verify.py --geometry-only` 可检查实体顶边和桥面，不必启动引擎。矩形台由宿主轴对齐生成，动态碰撞与视觉仍需实测。

## 连续输入复核

```bash
for run in forward chase fall wall hook; do
  bash experiments/space2/run.sh check "$run" || exit 1
done
python3 experiments/space2/verify.py
python3 tools/work_journey.py build/space2/evidence/fall.csv --source script
```

| 回放 | 起止 | 应当看到 |
| --- | --- | --- |
| forward | 底到右 | 基础能力快速穿过双凹，不启动大壳 |
| chase | 底到底 | 登上右岸，追过断桥，换岸取珠，追左壳，再下穿 |
| fall | 底到底 | 踩青壳，迟到落桥，借两块错台回到桥头 |
| wall | 右到顶 | 只开攀墙，从高台追到桥面再上竖井 |
| hook | 底到左 | 只开钩索，沿外侧折上，开闩出房 |

[Pilot](pilot.gd) 送按键和方向，采样每个 60 Hz 物理帧。verify.py 检查连续帧、角色与相机、出口、桥板变化、换岸和失手回收。它不能判断好不好玩。可用下列输入复核右口跟壳换岸、左口钩开门闩后反向换岸、晚追落桥以及独审的自主探路。同目录的 probe.csv 每次重写。

```bash
for test in rcatch lcatch lagged explore; do
  SPACE_PROBE="$(cat experiments/space2/study/probes/$test.json)" bash experiments/space2/run.sh check probe
  cp build/space2/evidence/{probe,$test}.csv
done
```

## 录屏

需 X11 显示和 FFmpeg。输出至 build/space2/evidence，可通过 SPACE_OUT 指定其它绝对路径。实机直接取视口，无声，每秒 30 帧。整房图在初始状态关闭跟随，以相同的像素比例渲染一次，不展示后续机关状态。

```bash
bash experiments/space2/run.sh atlas
bash experiments/space2/run.sh film chase
SPACE_PROBE="$(cat experiments/space2/study/probes/explore.json)" bash experiments/space2/run.sh film probe
```

[草图取舍](study/distill.json)与[几何意图](study/layout.md)保留当时的判断，房间是否成立请结合[复核记录](study/review.md)和实机画面判断。本目录材料用于复核，后续首轮构思不读取。
