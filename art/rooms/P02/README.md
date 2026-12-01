# P02 田埂反冲教学

[正式房间](../../../production/rooms/world/P02.json)占 2750 × 1409.7655 世界单位。西田和铃台相隔 285 单位。普通跳落到沟底，可以击退草虫，沿土肩回到原起跳位，或从贴近草根的窄口下到 P16。西行回到田头后，起跳再朝身后偏下开枪，可以在同一次腾空中抵达铃台。三铃由真实反冲和着陆驱动。

铃台东侧是量水渡架。站上车面互动后，方向输入驱动车面横过明渠；中途松杆会刹停，再次互动松开手柄，可以下行至 P19。东岸双脚落地的绞台标出收车点。其后的旧田渠有实底，可以越过，也可在渠底避开上岸的守虫，短跳翻回路面。

| 门 | P02 门线中心 | 回程站姿中心 | 接续处 |
| --- | --- | --- | --- |
| d001 → P01 | (0, 677.7655) | (68, 677.7655) | 西田水平地面 |
| d002 → P03 | (2750, 719.7655) | (2675, 719.7655) | 东田草路 |
| d009 → P16 | (400, 1309.7655) | (464, 1248) | 根穴，净宽 96；回跳登上右壁土肩 |
| d330 → P19 | (1600, 1409.7655) | (1664, 1348) | 明渠井，净宽 96；回跳登上右壁石肩 |

## 草皮与承重

西田上层回退踏面接入连续土肩；下层用木踏板收尾，外端的旧木桩脚扎在沟底。木桩从平原已有 mill_timber_bent 原画的右腿原尺寸取用。背土从丘脚延入根洞；所有能踩的土岸都由平原 47 邻接 TileSet 随实体绘制。根洞外的 G34 遮面左上角为 (192, 720)，尺寸为 448 × 692。它从上方土肩内部接到根室横廊，再延续至房间底，按世界坐标采样同一平原图集的草冠及土芯，每像素一世界单位。可在[制作脚本](build_scenery.py)的 `grass_cutaway` 中复现。近处只透出玩家周围的草土，退回战斗区后重新遮住；发现收据和 P16 实际访问分别保存。

## 实机复查

以下命令在仓库根目录运行。`grass` 走普通跳落沟、击退守虫、观察、退回、二次揭开、P16 往返和井阶回爬。`P02` 走初始反冲、量水渡架和东路干渠；`drain` 在半途松开渡架入 P19，往返后从左岸回到铃台。均由正式标题页真实触屏取枪开局。`ROOM_REVIEW_STILLS` 可指定现存目录，配合有图形的运行输出正常镜头。

```sh
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/v43_early_plains.gd -- grass
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/v43_early_plains.gd -- P02
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/v43_early_plains.gd -- drain
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p02_terrace.gd
```
