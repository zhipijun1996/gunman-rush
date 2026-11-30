# P17 旧路支龛

从 P04 草根下的 d010 落到旧桥台，抬头仍能从原口回到驿路。桥下漏进一拱河滩天光，西侧的风铃和几行泥鞋印通向残阶。站到最下一级，能同时看见浅泥床里的破陶罐、河道中的断墩和对岸的旧行囊。[正式房间](../../../production/rooms/world/P17.json)

可以从西岸跳过断墩去东端避雨处，先领旅人留下的无忧余音。步行落进泥床也安全，可以调查陶罐取得七枚金币，然后从墩脚普通跳上岸。两处各自记录领取；回程沿原阶从顶口跃回草径。首次到访无需墙跳、射击、装备或受伤。

## 构图与素材

| 部位 | 来源与装配 |
| --- | --- |
| 顶口与临水旧阶 | 顶口内沿承接 P04 的根土，采用 P04 已使用的 buried_track 裁片并收淡两侧。可踩旧阶、桥底、断墩和安全石台均由房间几何与平原／磨坊砌石 TileSet 绘制。 |
| 背河拱眼 | 以平原 stone_cellar 的砌石取出一孔圆拱。透过后桥面能看到 P02 的 irrigation_panorama 及 P04 的 road_watermeadow，水下是同一组岸线的折射倒影。它用普通背景层的视差随相机平移。 |
| 路途线索 | 平原 hanging_chime 的有脚短铃架放在旧阶；阶顶泥鞋印、泥床陶罐及碎片分别按实体表面原生像素生成。陶罐旁的金币由正式掉币美术和拾取服务呈现。 |
| 旧旅人的铺盖 | 从平原 market_stalls 原画中沿破边剪出一幅旧麻布，以 mill_timber_bent 截出的木杆架起。travel_bundle 原画摆在旁边。龛下的 G02 图标和领取提示均来自正式装备目录。 |

从仓库根目录运行下列命令可重建图层，并以真实控制器通过 P04 的双向门、检查安全落点、分别领取与回访。

```sh
python3 art/rooms/P17/bake_scenery.py
bash tools/godot.sh --headless --editor --path production --import
bash tools/godot.sh --headless --path production --fixed-fps 60 -s res://tests/plains_p17.gd
```

原速触控录制从新档拾枪后在 P04 西端接续，先入草再下到本房，故意走过陶罐上方，领取 G02 后向西折回调查陶罐，最后跃回 P04。取景位 decision、traveller、old_jar 和 returned 分别记录选择线路、到达石台、泥床取物和返回草径。[录制动作](play.gd) · [独立检验](../../../production/tests/plains_p17.gd)
