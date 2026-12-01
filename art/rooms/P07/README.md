# 驿路交战段

房源在 `production/rooms/world/P07.json`。东西两岸、装货前庭、射击端板驱动的斜轨驳台、两道卷闸、低路与高哨都用世界坐标独立布置。两波敌人由同一场遭遇控制。清场会打开卷闸，玩家在镇口候车棚旁互动结算 35 币。

`build.py` 使用风铃平原的 `market_stalls.png`、`storage_crates.png` 和 `mill_timber_bent.png` 搭建车旁装货台。木横梁对齐 72 × 80 实体的顶沿，两侧柱脚和卷包落在连续的平原草地上。卷闸外框沿用磨坊传动架。轨道两端沿屋顶岩腹的高低各装一支吊杆。驳台东行上升 56 像素，高过哨兵的站面。玩家可以站在盘的东半边小跳斜射，再落回盘上承接反冲；近地作战的玩家也可先打掉低位巡虫，沿两级实地从侧面进攻。

```bash
python3 art/rooms/P07/build.py --project production
python3 art/rooms/P07/review.py --work /tmp/p07-capture --output /tmp/p07-review
```

复拍需要图形显示、项目指定的 Godot、Python Pillow 和 FFmpeg。它在独立档中从 P01 拾枪，再从 P06 的东侧接点步行入场。视频保留触屏和声音，整图在第二波两敌存活、首波倒下、玩家已乘驳越过低位巡线且两闸闭合时按 2300×1025 原生比例拍摄。输出为 `P07.mp4` 与 `P07.png`。

`production/tests/plains_p07_retry.gd` 另走西侧上装货板和射击端板驱动的斜轨驳台，核实实际双向封门、敌方接触致死、返回最近休息点及重新入场。重试时保持轨车在初始站，沿低路击败整队，检查未操作端板仍能领同一笔 35 币。
