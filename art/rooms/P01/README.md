# P01 风铃坡起点

角色在西草场起身。地上的枪比出生点靠东 103 个世界单位，须走到枪旁按 ↑ / W 或点触屏「互动」拾取。两级下坡通往西侧林门；横闩由 F08 一侧开启。起身、拾枪和开箱各有独立进度。[房间实例](../../../production/rooms/world/P01.json)

晾草架的踏面比架下草地高 175 个单位。普通跳够不到木架；朝脚下开枪可以反冲登台，站稳后开箱，走过弹出的五枚钱币。沿架顶向东普通跳，可以直接落在有布旗的渠岸。错过木架会落在安全的第一条草沟。[宝箱事务测试](../../../production/tests/p01_loft_chest.gd)

渠岸脚面 y737，东侧晒架脚面 y719，两者净隔 320 个单位。站在西岸的东端能同时看到下方第一处落脚草沿与对岸风铃。从这里向东跳并朝身后斜下射击，会直接落上东侧晒架。再向东普通跳到较低的棚顶，走落时已到出口一侧。这条路线避开渠底的台阶和积土梗。

在同一初始枪和 60 Hz 正式角色上，满普通跳上升 150.4 个单位。以高出起跳面 18 个单位的对岸高度取下降段交点，普通跳的水平位移为 177.0；单发反冲在此次离散采样中最远为 412.4（第 38 帧，朝身后偏下 20°）。第 22 帧正下射击的最高记录为 304.4。实际渠边分别在第 14、21、34 帧开枪都能首次落上对岸晒架。逐帧走位使用同一角色输入和初始枪配置。[飞行取样脚本](measure_cut.gd)

无枪也能过房。失手可以落到渠底芦苇之间，踩草肩走过晒架下面。在 x2140 的干裂积土梗前可普通跳过；地面平射能破开它，回来时这个低口仍能通行。棚顶和棚下两路到 x2406 才会合，东侧留有能从 P02 走回来的草地。[实机首访](../../../production/tests/p01_opening.gd) · [触屏及键鼠往返](../../../production/tests/plains_intro_rooms.gd)

原生回放使用生产主场景和真实触控输入。以下命令中的 `P01` 走高路，改为 `low` 可看低路、射开积土梗和回访。关闭渲染时相同入口可用于自动检查。

```sh
bash tools/godot.sh --path production --rendering-method gl_compatibility --fixed-fps 30 --write-movie /tmp/p01.avi --script res://tests/v43_early_plains.gd -- P01
```

## 原生素材

所有构件按最终尺寸烘焙，实例以底边中心定位。木架后方是与 P02 连续的灌溉田野。西侧老树落在低田地表，低反差树线的切边埋入岸后。深色土层和草冠继续由正式平原 TileSet 绘制。

| 运行件 | 原料与处理 |
| --- | --- |
| `p01_forest_distance.png` | 取林缘双层树林原画的下排树冠，压低对比和饱和度后埋入坡后。[树林原画及来源](../../../assets/region_production_v3/spaces/woodland_two_depth_ridges_v2/) |
| `p01_forest_verge.png` | 取荆棘森林的扭根与枝冠，删去透明留白，按 285 px 宽导出，保留完整根脚。[森林原画及来源](../../../assets/forest_bible_v2/manifest.json) |
| `p01_loft_frame.png` | 两只石脚支起木柱与横梁，梁顶和木台对齐。[木构](../../../assets/plains_v07/native/mill_timber_bent.png) |
| `p01_wind_ribbon.png` | 原有布旗立在木台末端，杆脚贴在实际台板上。[布旗](../../../assets/plains_v07/native/aqi_ribbon.png) |
| `p01_verge_fence.png` | 原生田篱亦用于平原相邻房的接地构图。[田篱](../../../assets/plains_v07/native/orchard_fence.png) |

倒地与起身沿用角色原有的像素动作，最后一帧回到当前角色的站立姿态。草上的枪取自现行英雄武器原图，摆放与拾取由房间的 `p01_sidearm` 位置控制。宝箱使用同一套闭合与打开画件。[受伤后起身动作](../../../production/game/player/presentation/authored_poses.gd) · [地面枪](../../../production/assets/plains_v3/hero/weapon.png) · [闭合木箱](../../../production/assets/underworld_plains/actors/chest.png) · [打开木箱](../../../production/assets/underworld_plains/objects/opened_chest.png)

从仓库根目录运行以下命令可重建房间独立画件。试枪架的站立面由普通房现成木平台实例负责，木架画件提供承重构造。东侧第一处晒架的两个柱脚分别接在脚面 y842 和 y895 的真实草肩上，第二个棚架立在 y936 田床上。顶面使用平台原生碰撞。干裂积土梗取用平原石土原画的天然颗粒，褐色土块之间的裂缝贯穿顶面和两侧，露出后方田野。terrain.breakable 只在土梗完好时绘制这层表皮，破开时碰撞与土块一同撤除。[平原石土原画](../../../production/assets/plains_v8/painted_limestone_material.png)

```sh
python3 art/rooms/P01/build_scenery.py
```
