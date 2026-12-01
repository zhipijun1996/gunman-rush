# 风坡与林缘岔路 · v43

从 P04 的西口进入 P05 东岸。六币箱在东驿路的下层支沟，能看见箱的上路与箱底隔着真实地形；支沟荆棘送回本地安全点。西边低路有一只巡虫。可越过它走入 F01 的根脚，无 W 时可从同一口折返；带 W 回到前庭可以墙跳上根后路。

在岔口向西上两段草肩找到平嵌在地面的弹板。普通跳可回原肩，踩弹板后则可在空中调整方向，向西收进上层草脊。最后的短板与 P06 下岸使用同一落脚材质，纵向门位 x900。地表用区域原生 32 像素、47 邻接地形；原林带、根脚、木桩保持原画尺度。

全景为 1900 × 1425 世界像素，按一比一输出。

## 画件与来源

| 画件 | 原图与落点 |
| --- | --- |
| 田野、林线 | 远田与 P04 同源，采用 [P02 灌溉平原](../../../production/assets/scenery/p02/irrigation_panorama.webp)。[林线母图](coppice_master.webp) 由 OpenAI ImageGen 绘制，原始画布 2172×724。树冠从西向东递降为开阔草甸，运行层加雾并延伸林下土色。独立中景以水平 0.65、垂直 0.55 的倍率跟随真实相机。 |
| 坡腰与路桩 | 坡腰悬着与冻结版「倒钟田垄」同款的[小风铃](../../../production/assets/scenery/plains_trail/hanging_chime.png)，按原生 37×57 尺寸站在中段草肩。箱龛上方与上口对岸的小桩，来自[果园围栏](../../../production/assets/scenery/plains_trail/orchard_fence.png)带有草脚的一截。草沿与落脚点由区域 32 像素、47 邻接 TileSet 绘制。 |
| 山脊检修板 | 冻结根工程[检修踏板绘制](../../../game/presentation/world/plains_v07/plains_timber_surface.gd)所用的[旧磨坊木面](../../../assets/plains_v07/native/mill_walkway.png)。保留锯口和中央木纹的原像素尺度，删去内部四行。P06 的接板使用完整 137×12 木面，P05 取其东侧 80×12，西端压在草肩上。接板下方的承重木梁取自同组原生 [mill_beam_segment](../../../assets/plains_v07/native/mill_beam_segment.png)。中央山肩和巡虫路之间保留完整通路。 |
| 西侧林口 | 窄林带沿西侧真实根脚收进，与 F01 共用[历史 F01 林冠](../../../production/assets/world_elements/forest_stage/thorn_forest_v2.png)；林冠边缘保留本房林线母图的透明叶簇；林下只将近岸一段沉积土与树根接至低路，土色取 [P04 草岸剖面母图](../P04/earth_section_master.webp)，巡虫前方保留透光。近处种荚保留[原生荚壳](../../../production/assets/scenery/forest/thorn_forest_v2_seed_pods.png)的绿色冷光。 |
| F01 前庭 | 参照完整森林正式版本 `24e5957206d3e966e7c7a9e98ce4982fb28c2a8b` 的 `production/rooms/world/F01.json`。原房的蓝绿林冠、[old_trunk](../../../production/assets/scenery/forest/old_trunk.png) 与 [forest_detail](../../../production/assets/scenery/forest/forest_detail.png) 按原生比例布置。树皮在实体后仅露出窄条，两处根须立于真实草面，中央保留青绿雾光。 |

## 重建与实录

重新烘焙画件可运行 `python3 art/rooms/P05/build.py`。首次录制前运行 `bash tools/godot.sh --headless --path production --editor --import`。

普通房输入回归在 `production/tests/plains_p05.gd`。从工程根执行 `bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p05.gd`。在可绘图的桌面用 `bash art/rooms/plains_intro/record.sh P05 /tmp/windward` 导出原尺寸整房和原速触控视频；两条命令都使用独立存档。

[触屏实录脚本](play.gd) · [复录入口](../plains_intro/v29/record_windward.sh)
