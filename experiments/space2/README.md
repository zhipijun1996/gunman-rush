# 双铃渡 · 归巢 · 风铃平原 P06

[手机评审页](https://clock-whole-room.zhipijun1996.chatgpt.site/) · [初入](https://clock-whole-room.zhipijun1996.chatgpt.site/nest/atlas.webp) · [归巢后](https://clock-whole-room.zhipijun1996.chatgpt.site/nest/reunion.webp) · [归巢实机](https://clock-whole-room.zhipijun1996.chatgpt.site/nest/rescue.mp4)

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

## 归巢

两根牵绳共用两岸的红蓝标记。各自的风到达时松开一端并升起一侧渡板。双铃到位才可乘篮。用原来的跳跃和反冲落上帆篮，站稳后升空。到站往右跳上高巢，幼鸟才跟着飞过去。中途离开或到顶没跳上巢台，篮子会带着幼鸟回到井里等人。团聚后切入口，空篮可再用，两只鸟留在巢里。仍可直接从底口去右口。

## 回放验证

```bash
python3 experiments/space2/verify.py --geometry-only
for run in forward chase left fall wall hook rescue; do
  bash experiments/space2/run.sh check "$run" || exit 1
done
python3 experiments/space2/verify.py
python3 experiments/space2/check_return.py
python3 tools/work_journey.py build/space2/evidence/fall.csv --source script
```

| 回放 | 起止 | 观察 |
| --- | --- | --- |
| rescue | 底到底 | 右铃、左铃、登篮、起跳到巢、团聚、下穿离开 |
| forward | 底到右 | 低线穿过两凹，绕开铃架 |
| chase | 底到右 | 先右后左，踩两侧渡板，回看高架 |
| left | 底到右 | 先到左铃，换岸，从完整桥面离开 |
| fall | 底到底 | 右铃后晚到落桥，借错台回收 |
| wall | 右到顶 | 需攀墙，走中央木塔 |
| hook | 底到左 | 需钩索，沿外侧折上开闩 |

[Pilot](pilot.gd) 发送输入，记录 60 Hz 物理帧。verify.py 检查顶面、镜头、出口、击铃顺序、落板和失手回收。check_return.py 先验证贴墙行走与斜向反冲都被左端墙拦住，并能安全落回。另由脚本操作取得不同的铃状态，再由底口重入。按不同来向的试验分组，每组只改变前史，重入后使用同一份按键。[新增对照输入](study/ferry/)覆盖从上口先到巢台、不同解锁程度、反序、提前离篮、错过巢台和换口复乘。脚本不能判断趣味性或代签首遇。

## 取景与录屏

需 X11 和 FFmpeg。默认输出到 build/space2/evidence，可用 SPACE_OUT 覆盖。整房图用固定镜头，raised 回放到高架就位，reunion 回放到两鸟团聚。录像取自跟随视口，物理 60 Hz，画面 30 fps。按游戏事件用同一组波形混入声音。

```bash
bash experiments/space2/run.sh atlas
bash experiments/space2/run.sh raised
bash experiments/space2/run.sh reunion
bash experiments/space2/run.sh film rescue
```

## 本轮复盘

前一版把“有另一条路”当成了“值得绕远”。底口直达右口约 5.6 秒，绕双铃再穿过高架约 27 秒，省下的几次动作很难成为第一趟的理由。两者都是指定输入的用时。高架仍有回程价值，这次保留它。

本轮把玩家第一次经过的井底变成一件未完成的事。雏鸟在两根绳间扑翅，第一股风抵达时，玩家脚下多了一块能踩的板，眼前少了一根绳，另一端还被拴着。第二股风只让篮子能用。把小鸟送上去，取决于玩家回井、登篮和跳到巢边。这次走完后，巢里多了一只鸟，篮子空了。

- 已走过的六路共 4,850 个物理帧，位置、落地、出口、铃、桥、甲虫和闩门记录与上版一致。新增救援路线 2,176 帧，录屏与导出包逐帧对照。没有把回访状态接入正式存档。
- 首遇看图时，有人主动想把两只鸟送到一起。另一位 Agent 在脚本折返后接手操作 692 帧，选择继续探左路。原始[按键](study/ferry/detour.json)前 1,465 帧为脚本，手动分组输入的思考时间不计入回放。不能据此保证新玩家会主动登篮。
- 初始垂片容易被猜成把手，已响的左铃也容易被误认成开门机关。下一次真人测试先不讲救援流程，观察第一次看见雏鸟时想做什么、第一股风抵达后去哪里、第二次回井会不会跳上篮子。保留玩家选择离开的理由。
- 只敲一口、敲完不乘、从顶口先落巢、到站未上巢的试跑均未误算送达。复乘测试曾发现回落时换入口导致画面和碰撞错位，已重建在途的承重体。重入空篮可以复乘，团聚只发生一次。

[本版证据与独审](study/homecoming.json)仅供后续复核。以后遇到类似支线，可以先试着跳过它，再问少体验了什么。具体的回报跟随房间使命，不要求重复救援题材。

## 上一版核验

[双铃高架版](https://clock-whole-room.zhipijun1996.chatgpt.site/crossing.html)对应 `b4c9b1054`。下面的帧数和复核意见限于该版。

[三份首遇、三项独审、总监裁决与版本指纹](study/regional.json)只支持本轮灰盒。原作者、首遇和复审分开。首遇与两项专业复核看过截图或连续抽帧，路线复核由另一位 Agent 在 Godot 中分步输入，思考时游戏暂停。操作从左侧失手、重试至击铃，折返后发现渡板并借它登上右岸。可重放这组[实际按键](study/reentry/independent.json)。

```bash
SPACE_PROBE="$(cat experiments/space2/study/reentry/independent.json)" bash experiments/space2/run.sh check probe
```

实机录屏和导出包六路共 4,850 个物理帧的角色、镜头和机关状态一致。左侧亮缝封住后，首遇者在贴近时辨出下层是墙，上层闩后才像出口。初入仍有人把卷绳器看成拉手，在铃下也可能挡住提示。还需真人原速核对桥面预警、底口辨认和第二声铃后能否发现画外的高架。未核验手机实时操作或正式内容。

## 版本边界

[上轮四稿与试验](study/review.md)、[旧几何](study/layout.md)、study/probes 与 study/audit.json 对应 `6c1676a92` 的《双弧追珠》。旧录像保留在[上版评审页](https://clock-whole-room.zhipijun1996.chatgpt.site/previous.html)。区域二创从已选方案接续，新独审独立记录。历史作者稿和本次结果不得放入下一间房的匿名首轮。
