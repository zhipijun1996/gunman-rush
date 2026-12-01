# P05 林缘回折道

本房在风铃平原的西界，原尺寸为 1900 × 1425。东门 d004 承接 P04 的西路。低处的 F01 树根与头顶的 P06 接板是两个方向的目的地，西墙只在低林道的位置留有开口。

东驿路下到长草地时，可以先停步观察。一只巡虫往返于分岔和路桩上方。玩家可以提前开火，也可以等它回头，跳起向身后开枪，越过它后决定往哪里走。上方木架可以站稳，回身向下清路。沿另一边走下沟台即可进入西边的 F01 前庭；向东折进路桩下，跳过荆棘能开六币箱。碰荆棘将损失一颗心并回到本支沟的干脚位。

西岸果棚还是第三处选择。从棚下向左走，凹袋深处的一只小箱和守在它上方的失步游兵会一起进入正常镜头。游兵前冲前会蓄势；棚岸比它的石台高 45 个世界单位，玩家可以留在草岸等它扑空再向下射击。往左走到底开箱，沿原来的三处草肩跳回棚下即可继续走弹板。箱位脚面是 [391,762]，开箱后实际散出四枚金币，游兵另掉五币。它们和东侧路桩下的原六码箱分别记账。新箱使用房间内的 `interaction.coin_chest`，身份为 `chest:P05/orchard_pocket_chest`；路桩箱沿用锁包的 `scatter22_P05`。[小箱行为](../../../docs/data/mechanisms/interaction.coin_chest.md) · [平原敌人](../../../docs/data/enemies/plains.md)

低处的林道有第二只觅食虫。站在侧沟的高脚位能看见它和路桩上悬挂的响果。响果在未中弹时保持安静。子弹击中后，326 世界单位内能走到响果位置的地面敌人才会调查。觅食虫会离开西侧巡区，向东走到桩下，从抵达时起停留 3.6 秒，再回到原巡线。可从高脚位跃过它，趁它调查时沿林道继续向西；上方的路敌在听觉范围外。响果使用正式的 [G17 诱敌声源](../../../docs/data/mechanisms/interaction.sound_lure.md) 的平原原生挂架；支脚直接落在沟底草面。首次能抵达 F01 根墙脚，带 W 回访可攀上墙后的苔台。

上路经过木架和西岸歇棚。歇棚及旁边的标牌在同一片长草面上；站在草面右端，能同时看见西上岩檐下的金芽和东岸弹板。用初始枪射中芽，枝条从 22 伸长至 153 个世界单位。玩家有 3.2 秒开始过沟，随后枝条会逐渐收回。由歇棚折向东登上弹板，再往西落在这根会收缩的实物上，普通跳即可登顶。直接踩弹板而没有准备落点，按相同方向起跳会落回果棚；可以就近再次试射，也可以下到林路。枝条与弹板分别是正式机关 [G31](../../../docs/data/mechanisms/terrain.extending.md) 与 [G07 弹射器](../../../docs/data/mechanisms/traversal.launcher.md) 的房间实例。

弹板旁草面到最后的木面高 335 世界单位。实测普通跳上升 150.35；单发初始枪向下射击，逐帧枚举 64 个起跳后开火时机，最大值是第 22 帧的 304.34。上口 d005 相邻两房共用原生木纹，两侧岸体和木梁在同一位置相接；地面短板的东端仍被上房木梁挡住，真正的通路在梁的西侧。

## 画件与来源

| 画件 | 原图与落点 |
| --- | --- |
| 田野、林线 | 远田与 P04 同源，采用 [P02 灌溉平原](../../../production/assets/scenery/p02/irrigation_panorama.webp)。[林线母图](coppice_master.webp) 由 OpenAI ImageGen 绘制，原始画布 2172×724。树冠从西向东递降为开阔草甸，运行层加雾并延伸林下土色。独立中景以水平 0.65、垂直 0.55 的倍率跟随真实相机。 |
| 坡腰与路桩 | 坡腰悬着与冻结版「倒钟田垄」同款的[小风铃](../../../production/assets/scenery/plains_trail/hanging_chime.png)，按原生 37×57 尺寸站在中段草肩。箱龛上方与上口对岸的小桩，来自[果园围栏](../../../production/assets/scenery/plains_trail/orchard_fence.png)带有草脚的一截。草沿与落脚点由区域 32 像素、47 邻接 TileSet 绘制。 |
| 山脊检修板 | 冻结根工程[检修踏板绘制](../../../game/presentation/world/plains_v07/plains_timber_surface.gd)所用的[旧磨坊木面](../../../assets/plains_v07/native/mill_walkway.png)。保留锯口和中央木纹的原像素尺度，删去内部四行。P06 的接板使用完整 137×12 木面，P05 取其东侧 80×12，西端压在草肩上。接板下方的承重木梁取自同组原生 [mill_beam_segment](../../../assets/plains_v07/native/mill_beam_segment.png)。上檐向下回入西岩壁；下方工作板用原生木架跨在沟脚，人物可以从双腿之间穿过。 |
| 西侧林口 | 窄林带沿西侧真实根脚收进，与 F01 共用[历史 F01 林冠](../../../production/assets/world_elements/forest_stage/thorn_forest_v2.png)；林冠边缘保留本房林线母图的透明叶簇；林下只将近岸一段沉积土与树根接至低路，土色取 [P04 草岸剖面母图](../P04/earth_section_master.webp)，低林路前方保留透光。近处种荚保留[原生荚壳](../../../production/assets/scenery/forest/thorn_forest_v2_seed_pods.png)的绿色冷光。 |
| F01 前庭 | 参照完整森林正式版本 `24e5957206d3e966e7c7a9e98ce4982fb28c2a8b` 的 `production/rooms/world/F01.json`。原房的蓝绿林冠、[old_trunk](../../../production/assets/scenery/forest/old_trunk.png) 与 [forest_detail](../../../production/assets/scenery/forest/forest_detail.png) 按原生比例布置。树皮在实体后仅露出窄条，两处根须立于真实草面，中央保留青绿雾光。 |
| 西岸歇棚、双脚木架 | 折返点的草棚采用区域 `waiting_shelter.png`，完整贴在西岸的长草面上。下层工作板由同区域 `mill_timber_bent.png` 两侧原生构件撑在同一沟台，两个支脚均落到实际土面。 |

## 重建与实录

重新烘焙画件可运行 `python3 art/rooms/P05/build.py`。首次录制前运行 `bash tools/godot.sh --headless --path production --editor --import`。

普通房输入回归在 `production/tests/plains_p05.gd`。从工程根执行 `bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p05.gd`。在可绘图的桌面用 `bash art/rooms/P05/record.sh /tmp/windward` 导出原尺寸整房和三次独立新档的原速触控视频。`P05.mp4` 从棚边走进左下凹袋，记录游兵的预警、冲锋、反击、实际开箱拾币和攀回棚岸。`P05-town.mp4` 演示弹空退回、射芽再过；`P05-forest.mp4` 演示低道诱敌、越过觅食虫进入森林。

[触屏实录脚本](play.gd) · [凹袋与两条主路的复录入口](record.sh)

首访低林口取证与真实起跳包络也能从同一触控入口复播。在已设置 `DISPLAY` 的桌面端运行以下命令；前一项分别保存门前、走过 d222 后的正常跟随镜头。后一项从东岸平地实试全部起跳后 0–63 帧朝下开枪的时机，以及一次不射击的完整跳。

```sh
mkdir -p /tmp/p05-west
P05_REVIEW_STILLS=/tmp/p05-west bash tools/godot.sh --path production --fixed-fps 30 --script "$PWD/art/rooms/P05/play.gd" -- west
bash tools/godot.sh --headless --path production --fixed-fps 60 --script "$PWD/art/rooms/P05/play.gd" -- envelope
```
