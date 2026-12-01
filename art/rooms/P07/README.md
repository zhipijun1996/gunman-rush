# 驿路交战段

房源在 `production/rooms/world/P07.json`。东西两岸、装货前庭、可射击的载货驳台、两道卷闸、低路与高哨都用世界坐标独立布置。两波敌人由同一场遭遇控制。清场会打开卷闸，玩家在镇口候车棚旁互动结算 35 币。

`build.py` 从风铃平原已有的廊台、磨坊木架和传动架原生像素裁出货台与卷闸外框。静态外框和可动门体分开绘制。

```bash
python3 art/rooms/P07/build.py --project production
python3 art/rooms/P07/review.py --work /tmp/p07-capture --output /tmp/p07-review
```

复拍需要图形显示、项目指定的 Godot、Python Pillow 和 FFmpeg。它在独立档中从 P01 拾枪，再从 P06 的东侧接点步行入场。视频保留触屏和声音，整图在第二波两敌存活、首波倒下、玩家已乘驳越过低位巡线且两闸闭合时按 2300×1025 原生比例拍摄。输出为 `P07.mp4` 与 `P07.png`。

`production/tests/plains_p07_retry.gd` 另走西侧上装货板和可射击的载货驳台，核实实际双向封门、敌方接触致死、返回最近休息点及重新入场。
