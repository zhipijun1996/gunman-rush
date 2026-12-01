# P05 林缘回折道

本房在风铃平原的西界，原尺寸为 1900 × 1425。东门 d004 承接 P04 的西路。低处的 F01 树根与头顶的 P06 接板是两个方向的目的地，西墙只在低林道的位置留有开口。

从东驿路向西走到缺口，能看到木架顶和下方沟台。走低路可绕开巡虫进入森林，或从叉路向东折进箱子下方，越过真荆棘后在路桩后面打开六币箱。荆棘失误时回到本支沟的干脚位。持初始枪即可到 F01 根墙脚，带 W 回访可爬过墙，站上后面的苔台。

高路沿两侧岸体往返折行。从东驿路向西登木架，跨到西岸歇棚，再向东跳上检修台和风铃旁的弹板。踩板后朝西接住高岩檐，最后从压住西岸的短木面向上穿 d005。东侧板面到最终短板高 335 世界单位。初始枪与普通控制器在该处测得普通跳上升 150.35，起跳后逐帧枚举的 64 种朝下开枪时机中，第 22 帧最高，为 304.34，距短板仍差 30.66。错把弹射方向带回东岸会落回原板，只需再靠近一次。走上高檐后从边缘落下，可在内台或下方林路继续游戏。d005 两侧的落脚板采用同源原生木纹与同一片天空，靠近平板东端起跳会碰到上房木梁的底面。

## 画件与来源

| 画件 | 原图与落点 |
| --- | --- |
| 田野、林线 | 远田与 P04 同源，采用 [P02 灌溉平原](../../../production/assets/scenery/p02/irrigation_panorama.webp)。[林线母图](coppice_master.webp) 由 OpenAI ImageGen 绘制，原始画布 2172×724。树冠从西向东递降为开阔草甸，运行层加雾并延伸林下土色。独立中景以水平 0.65、垂直 0.55 的倍率跟随真实相机。 |
| 坡腰与路桩 | 坡腰悬着与冻结版「倒钟田垄」同款的[小风铃](../../../production/assets/scenery/plains_trail/hanging_chime.png)，按原生 37×57 尺寸站在中段草肩。箱龛上方与上口对岸的小桩，来自[果园围栏](../../../production/assets/scenery/plains_trail/orchard_fence.png)带有草脚的一截。草沿与落脚点由区域 32 像素、47 邻接 TileSet 绘制。 |
| 山脊检修板 | 冻结根工程[检修踏板绘制](../../../game/presentation/world/plains_v07/plains_timber_surface.gd)所用的[旧磨坊木面](../../../assets/plains_v07/native/mill_walkway.png)。保留锯口和中央木纹的原像素尺度，删去内部四行。P06 的接板使用完整 137×12 木面，P05 取其东侧 80×12，西端压在草肩上。接板下方的承重木梁取自同组原生 [mill_beam_segment](../../../assets/plains_v07/native/mill_beam_segment.png)。上檐向下回入西岩壁；下方工作板用原生木架跨在沟脚，人物可以从双腿之间穿过。 |
| 西侧林口 | 窄林带沿西侧真实根脚收进，与 F01 共用[历史 F01 林冠](../../../production/assets/world_elements/forest_stage/thorn_forest_v2.png)；林冠边缘保留本房林线母图的透明叶簇；林下只将近岸一段沉积土与树根接至低路，土色取 [P04 草岸剖面母图](../P04/earth_section_master.webp)，巡虫前方保留透光。近处种荚保留[原生荚壳](../../../production/assets/scenery/forest/thorn_forest_v2_seed_pods.png)的绿色冷光。 |
| F01 前庭 | 参照完整森林正式版本 `24e5957206d3e966e7c7a9e98ce4982fb28c2a8b` 的 `production/rooms/world/F01.json`。原房的蓝绿林冠、[old_trunk](../../../production/assets/scenery/forest/old_trunk.png) 与 [forest_detail](../../../production/assets/scenery/forest/forest_detail.png) 按原生比例布置。树皮在实体后仅露出窄条，两处根须立于真实草面，中央保留青绿雾光。 |
| 西岸歇棚、双脚木架 | 折返点的草棚采用区域 `waiting_shelter.png`，完整贴在西岸的长草面上。下层工作板由同区域 `mill_timber_bent.png` 两侧原生构件撑在同一沟台，两个支脚均落到实际土面。 |

## 重建与实录

重新烘焙画件可运行 `python3 art/rooms/P05/build.py`。首次录制前运行 `bash tools/godot.sh --headless --path production --editor --import`。

普通房输入回归在 `production/tests/plains_p05.gd`。从工程根执行 `bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p05.gd`。在可绘图的桌面用 `bash art/rooms/plains_intro/record.sh P05 /tmp/windward` 导出原尺寸整房和原速触控视频；两条命令都使用独立存档。

[触屏实录脚本](play.gd) · [复录入口](../plains_intro/v29/record_windward.sh)

首访低林口取证与真实起跳包络也能从同一触控入口复播。在已设置 `DISPLAY` 的桌面端运行以下命令；前一项分别保存门前、走过 d222 后的正常跟随镜头。后一项从东岸平地实试全部起跳后 0–63 帧朝下开枪的时机，以及一次不射击的完整跳。

```sh
mkdir -p /tmp/p05-west
P05_REVIEW_STILLS=/tmp/p05-west bash tools/godot.sh --path production --fixed-fps 30 --script "$PWD/art/rooms/P05/play.gd" -- west
bash tools/godot.sh --headless --path production --fixed-fps 60 --script "$PWD/art/rooms/P05/play.gd" -- envelope
```
