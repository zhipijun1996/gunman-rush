# 双铃渡 · 风铃平原 P06

[手机评审页](https://clock-whole-room.zhipijun1996.chatgpt.site/) · [初入](https://clock-whole-room.zhipijun1996.chatgpt.site/bells/atlas.webp) · [双铃后](https://clock-whole-room.zhipijun1996.chatgpt.site/bells/raised.webp) · [六段实机](https://clock-whole-room.zhipijun1996.chatgpt.site/bells/tour.mp4)

第五阶段的区域二创，隔离动态灰盒。房间 2950 × 1700，镜头 800 × 450，角色 24 × 36。沿用 production 运动、反冲、附墙、钩索和输入，临时形象与界面来自 art0。关内反馈和合成声音只在实验内使用。没有跨房接缝、正式资产、经济和存档。手机页仅供看图与看录像。

## 先走一趟

按项目配置准备锁定的 Godot 与资源。仓库根目录执行以下命令。stage 仅首次执行，复制生产工程到 build/space2/project 并链接两个实验目录。生产版本变化后请移开旧副本再 stage。

```bash
bash experiments/space2/run.sh stage
bash experiments/space2/run.sh play
```

默认由底口进入。数字键 1 底、2 右、3 顶、4 左，用于测试不同来向，换入口保留本轮变化。Tab 切换能力，R 清空重试。首次体验者只看操作和无标注的实机，不传本页、房名和任务目标。

## 空间和动作

[几何与机关位置](layout.json)共用一套坐标。承重顶面保持水平。两翼打开天空，左岸从岩拱下穿，错开短栈与岩肩。中间的井岸用横梁落到墩上，右岸把铃座与回程桥分成两层。背景支撑允许穿行。左下端墙与上面闩座实体相接，唯一的西侧出口在闩门层。

直穿下廊可避开全部铃架。另一条路从任一侧登高，对准铜铃下的铃舌发动反冲，背向铃架回到渡口。途经和停留不触发。每口铃带起一侧渡板，右铃还会打开桥面。双铃归位后，甲虫头顶的高架接通。下路保留，熟练走下路可能更快。原收集珠和自动滚壳已移除。小甲虫能挡路、被踩和落入凹槽，实验中不扣血。

## 回放验证

```bash
python3 experiments/space2/verify.py --geometry-only
for run in forward chase left fall wall hook; do
  bash experiments/space2/run.sh check "$run" || exit 1
done
python3 experiments/space2/verify.py
python3 experiments/space2/check_return.py
python3 tools/work_journey.py build/space2/evidence/fall.csv --source script
```

| 回放 | 起止 | 观察 |
| --- | --- | --- |
| forward | 底到右 | 低线穿过两凹，绕开铃架 |
| chase | 底到右 | 先右后左，踩两侧渡板，回看高架 |
| left | 底到右 | 先到左铃，换岸，从完整桥面离开 |
| fall | 底到底 | 右铃后晚到落桥，借错台回收 |
| wall | 右到顶 | 需攀墙，走中央木塔 |
| hook | 底到左 | 需钩索，沿外侧折上开闩 |

[Pilot](pilot.gd) 发送输入，记录 60 Hz 物理帧。verify.py 检查顶面、镜头、出口、击铃顺序、落板和失手回收。check_return.py 先验证贴墙行走与斜向反冲都被左端墙拦住，并能安全落回。另由脚本操作取得不同的铃状态，再由底口重入。按不同来向的试验分组，每组只改变前史，重入后使用同一份按键。脚本不能判断趣味性或代签首遇。

## 取景与录屏

需 X11 和 FFmpeg。默认输出到 build/space2/evidence，可用 SPACE_OUT 覆盖。整房图用固定镜头，raised 真实回放到高架就位。录像取自跟随视口，物理 60 Hz，画面 30 fps。按游戏事件用同一组波形混入声音。

```bash
bash experiments/space2/run.sh atlas
bash experiments/space2/run.sh raised
bash experiments/space2/run.sh film chase
```

## 本轮核验

[三份首遇、三项独审、总监裁决与版本指纹](study/regional.json)只支持本轮灰盒。原作者、首遇和复审分开。首遇与两项专业复核看过截图或连续抽帧，路线复核由另一位 Agent 在 Godot 中分步输入，思考时游戏暂停。操作从左侧失手、重试至击铃，折返后发现渡板并借它登上右岸。可重放这组[实际按键](study/reentry/independent.json)。

```bash
SPACE_PROBE="$(cat experiments/space2/study/reentry/independent.json)" bash experiments/space2/run.sh check probe
```

实机录屏和导出包六路共 4,850 个物理帧的角色、镜头和机关状态一致。左侧亮缝封住后，首遇者在贴近时辨出下层是墙，上层闩后才像出口。初入仍有人把卷绳器看成拉手，在铃下也可能挡住提示。还需真人原速核对桥面预警、底口辨认和第二声铃后能否发现画外的高架。未核验手机实时操作或正式内容。

## 版本边界

[上轮四稿与试验](study/review.md)、[旧几何](study/layout.md)、study/probes 与 study/audit.json 对应 `6c1676a92` 的《双弧追珠》。旧录像保留在[上版评审页](https://clock-whole-room.zhipijun1996.chatgpt.site/previous.html)。区域二创从已选方案接续，新独审独立记录。历史作者稿和本次结果不得放入下一间房的匿名首轮。
