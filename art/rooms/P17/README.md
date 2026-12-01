# P17 旧路支龛

v43 的 P17 包络为 1925 × 725。沿 P04 草下通道从 d010 落到 P17 的旧桥台，脚下高程为 78，顶口中心在 x=475。抬头仍能从原口回到驿路。桥下漏进一拱河滩天光，西侧的风铃和几行泥鞋印通向残阶。站到最下一级，能同时看见浅泥床里的木箱、河道中的断墩和对岸的旧行囊。[正式房间](../../../production/rooms/world/P17.json)

可以从西岸跳过断墩去东端避雨处，先领旅人留下的无忧余音。步行落进泥床也安全，可以打开木箱，拾起弹到泥床上的七枚金币，然后从墩脚普通跳上岸。两处各自记录领取；回程沿原阶从顶口跃回草径。首次到访无需墙跳、射击、装备或受伤。

## 构图与素材

| 部位 | 来源与装配 |
| --- | --- |
| 顶口与临水旧阶 | 顶口内沿承接 P04 的根土，采用 P04 已使用的 buried_track 裁片并收淡两侧。可踩旧阶、桥底、断墩和安全石台均由房间几何与平原／磨坊砌石 TileSet 绘制。 |
| 背河拱眼 | 以平原 stone_cellar 的砌石取出一孔圆拱。透过后桥面能看到 P02 的 irrigation_panorama 及 P04 的 road_watermeadow，水下是同一组岸线的折射倒影。它用普通背景层的视差随相机平移。 |
| 路途线索 | 平原 hanging_chime 的有脚短铃架放在旧阶；泥鞋印贴在阶顶。泥床的木箱由公共金币宝箱机关组装，开盖后按世界锁包金额弹出金币。 |
| 旧旅人的铺盖 | 从平原 market_stalls 原画中沿破边剪出一幅旧麻布，以 mill_timber_bent 截出的木杆架起。travel_bundle 原画摆在旁边。龛下的 G02 图标和领取提示均来自正式装备目录。 |

从仓库根目录运行下列命令可重建图层，并以真实控制器通过 P04 的双向门、检查安全落点、分别领取与回访。

```sh
python3 art/rooms/P17/bake_scenery.py
bash tools/godot.sh --headless --editor --path production --import
bash tools/godot.sh --headless --path production --fixed-fps 60 -s res://tests/plains_p17.gd
```

运行 `bash art/rooms/plains_intro/record.sh P17 /tmp/plains-room-review`。原速触控录制从新档拾枪后在 P04 西端接续，沿断桥尽头的桥墩走下到草幕，经过回程木肩，再下到本房。角色故意跃过木箱上方，领取 G02 后向西折回开箱拾币，最后跃回 P04。录制包含东侧举起装备的近景、泥床开箱与返回草径的实机画面。[录制动作](play.gd) · [独立检验](../../../production/tests/plains_p17.gd)
