# 风铃平原 P07 · 晒帆坳

[手机整房图](https://clock-crosswind.zhipijun1996.chatgpt.site/?view=atlas) · [跟随镜头](https://clock-crosswind.zhipijun1996.chatgpt.site/?view=frames&shot=0716) · [主片与灰盒](https://clock-crosswind.zhipijun1996.chatgpt.site/?view=film) · [下路与回访](https://clock-crosswind.zhipijun1996.chatgpt.site/?view=film&route=low) · [原稿与返工对照](https://clock-crosswind.zhipijun1996.chatgpt.site/?view=design)

[总监裁决](verdict.md)通过隔离样板。房间为 2300 × 1025，左接 P06，右接 P08。试作按端口模拟进出，尚未接入世界。到达右岸后要主动完成放行。用户已选定[《晨潮》画风](../../docs/bible/dawn_style.md)，P07 本身待用户评估。

## 从空白到实走

1. [选房](choice.md)后按[使命](study/contract.json)分给两位独立作者。先看 [01](study/01.svg)、[02](study/02.svg) 和[初读](study/observe.txt)，再揭示[一稿行动](study/01.md)与[二稿行动](study/02.md)。[空间](study/space.md)和[玩法](study/play.md)顾问分别评估。总监[取舍](study/distill.json)后，由原作者[二创](study/revision.svg)。[选择理由](study/decision.txt)记录了放弃升降机构的代价。
2. [区域合流](study/direction.md)后确定[两次引撞与失手后的走法](layout.md)。[第一轮首遇](study/grey/first0.md)有人想等门自开。[总监退修](study/grey/gverdict.md)同时追问能否主动反击、跳过追兵后怎样恢复、短跳能否看清落点、跟随镜头是否还认得尾帆。
3. [美术方向](art-direction.md)沿用 V45 动作、《晨潮》角色合成、天空和三道草坡。[帆布、拼缝和远景运动](skyline/README.md)按新空间制作，近景岩翼、闸门、飞虫与局部反馈随本房状态绘制。返工版收起草沿外的直切暗边，挪动尾帆，调整宽缝取景，修正[第二只飞虫的受击方向](cast/README.md)。一间相邻房验证了这些层能组合，不能据此估计其他区域的成本。
4. 返工版另做[首遇](study/first1.md)、[视觉](study/a2.md)、[玩法](study/p2.md)与[独立实走](study/q2.md)。[审核状态](study/status.txt)对应本轮归档。实走者只按画面分批输入，在同一局经历受击和折返，物理帧 0 至 1413 首次右出。组间停时。网页视频另用确定性输入录制。原速识别、真人反应、死亡、跨房保存和设备手感仍需验证。

## 复现

在仓库根目录操作。首次使用时先准备 V45 副本，已有副本可跳过首行。交互和图像采集需要可用的 X11 DISPLAY，编码需要 ffmpeg 与 ffprobe。运行目录为 build/crosswind。输入、回访与每条路线的结果见[操作说明](routes.md)。

```bash
bash experiments/space2/run.sh stage
bash experiments/crosswind/run.sh play art
bash experiments/crosswind/run.sh play grey
```

```bash
set -eu
here=experiments/crosswind
for route in show miss skip recover retry return low; do
    bash "$here/run.sh" sim grey "$route"
done
for layer in grey art; do
    bash "$here/run.sh" atlas "$layer"
    bash "$here/run.sh" film "$layer" show
    python3 "$here/encode.py" "$layer-show"
done
CW_KEYS=80,178,214,260,322,346,386,432,442,532,590,642,716,748,754,772,796,800,900,1006,1086,1146,1190 bash "$here/run.sh" keys art show
bash "$here/run.sh" film art low
python3 "$here/encode.py" art-low
python3 "$here/verify.py"
```

主片和同路灰盒各 602 帧，下路片 805 帧，均为 1280 × 720，30 fps，无声。主片 1204 个物理步核对角色、镜头、闸态和遭遇事件。另用 `bash experiments/crosswind/run.sh bench art show` 测 t180–299。云端 llvmpipe 去掉前十帧，采样回调至绘制后回调耗时中位数 89.2 ms，纹理监视器峰值 273.4 MiB。这里只计该区间，不能换算成手机帧率。

按需用两个终端复查独立操作。在第一个终端运行 `CW_LIVE=1 CW_PROBE='[["wait",18]]' bash experiments/crosswind/run.sh session art live`。第二个终端运行 `python3 experiments/crosswind/step.py art` 查看当前帧路径，追加 JSON 动作组继续，传入 `'[]'` 结束。保留此前记录时先移走旧的 art-live-session 目录。

[独立实走的 37 组输入](study/live-inputs.txt)取自操作者结束后的记录。用下列命令在灰盒重放，不加载示范路线。此次与实走到第一次右出为止的 1414 个物理步及事件逐项相同。仅实走在关闭交互会话时多一帧。重放不计为第二次首遇。

```bash
CW_PROBE="$(cat experiments/crosswind/study/live-inputs.txt)" bash experiments/crosswind/run.sh sim grey live
echo 'e188bc76e5b9b9bb9ecca56b98f86b230634ed8fd60057f6d64537dfd23429c7  build/crosswind/grey-live-sim/trace.csv' | sha256sum -c -
```
