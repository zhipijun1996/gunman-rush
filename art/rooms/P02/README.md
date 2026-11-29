# P02 田埂反冲教学

[正式房间](../../../production/rooms/world/P02.json)采用 v29 的 1650 × 845.8593 局部空间。玩家从 P01 经过西边界进入，站在海拔相同的起跳地与三铃台之间。全速普通跳会落入排水沟；从西田起跳后朝身后放枪并落稳，三铃应声一次。东侧 186 单位的错高缺口可以普通跳过去，回程则可借后坐力登上较高的铃台。

| 门 | P02 本地门线中心 | P02 回程的站姿中心 | 看到和用到的地形 |
| --- | --- | --- | --- |
| d001 → P01 | (0, 413.8593) | (60, 413.8593) | 上层水平草田和远端铃架 |
| d002 → P03 | (1650, 425.8593) | (1590, 425.8593) | 草田高岸和短篱，路面平进峡谷 |
| d009 → P16 | (240, 785.8593) | (304, 732) | 西下根洞，右壁有三层回程落脚面 |
| d330 → P19 | (960, 845.8593) | (896, 786.8593) | 铃台下的排水井，回程落在左壁龛 |

西下的草径有独立前景。玩家靠近内侧低台才揭示入口并写入发现，离开后草皮重新遮住井口。西侧土壁接到根部，左右两座通口都朝下。v29 中 P16、P19 提供可往返的接收廊。低沟草虫留在回退阶背后的草径内，东田草虫沿宽路巡行。首跳起跳面、铃台、井口和门侧落脚处均留给观察和移动。

## 原生美术

实体由登记的风铃平原 47 邻接 TileSet 绘制。草冠、边墙、井唇、岩台底面和内凹角均取自同一张 32 px 图集，站立面和两井净空由关卡碰撞决定。三铃架、芦苇、篱笆位于平台后方。草幕为单独的 G34 前景机关，尺寸 224 × 284，左上角 (128, 562)。[平原 TileSet](../../../production/terrain47/windchime_plains.tres) · [独立景件制作源](build_scenery.py)

在仓库根目录运行以下命令检查实机控制。整房原图和正式机位录像采用[三房录制入口](../plains_intro/v29/README.md)。

```sh
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p02_terrace.gd
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/p02_connections.gd
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/p02_death_recovery.gd
```
