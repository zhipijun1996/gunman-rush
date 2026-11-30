# P05 林缘低口

从 P04 向西进入 P05。东侧草冠路的尽头能看到两处落点。沿渐高的草肩往西上行，经过坡腰风铃，走到探出坡顶的短木踏面，再向上跃入 P06。落到下方观察台，则可继续向西，经巡虫活动的低路进入森林，或向东回头去拿六枚金币。[正式房源](../../../production/rooms/world/P05.json)

## 高路与森林低口

登高时，先从东侧草路看见第一处足面，再从坡腰的风铃看见伸到天光里的木踏面。末板宽 80，高 12；西端压住草肩 20，东端可站在上门线正下方。P06 的开口由两片实草岸围出，上房用于接人的木面搭在右岸草边，身后的小路桩可用于辨认来路；往左踏入缺口即回到下房同一块检修板。[坡腰接台](../../../production/rooms/world/receivers/P06.json)

冻结根工程的「倒钟田垄」有一处同类室外纵向接驳。倒数第二块接板能看见末板，最后一次向上跳从天际进入「倒铃果园」下口的草岸。P05 取用这一视线次序与同源木料，踏面的支点由本房连续山肩提供。[倒钟田垄](../../../config/world/rooms/P-R04.json) · [果园接收侧](../../../config/world/rooms/P-R25.json)

从峰顶沿西侧水平踏面下降，最下一级止于房内的实壁。向东迈出内台才落到贯通森林的低路。自 F01 返回可从低路登内台，朝露出的轴心开枪，把收起的[转向梁](../../../docs/data/mechanisms/platform.rotating_beam.md)放平，跃回山肩。主路从东侧上行可直接登顶。

上下房在 d005 两端按门线平移复用同一对草岸和接板下方的木梁。P05 末板可从木梁左侧的天光穿出；在木梁正下方起跳会碰到梁底。上房踏面和下房梁底在跨房时衔接。

西侧 d222 在获得爬墙前即可通过。F01 前庭的青绿林冠将角色衬在实墙边缘，落地后可同时看见草沿、墙脚和根后踏面。初始枪的反冲不足以越过整面墙；携带 G08 的爬墙能力回访时，可以沿同一实壁上攀，落在后侧苔脊。[森林前庭](../../../production/rooms/world/receivers/F01.json)

## 路桩边的六枚金币

小木桩长在东侧草路顶上。由路背绕入后，从肩台朝箱子跳过沟底的一束荆棘。实体箱的锁扣和脚座露在草台上，后面可以望见远田。站在箱边互动，可拾取六枚金币。主路上方和浅沟底都不能隔着地面开箱；存档使用 v38 的一次性收入身份 `scatter22_P05`。

## 构图与素材

| 画件 | 原图与落点 |
| --- | --- |
| 田野、林线 | 远田与 P04 同源，采用 [P02 灌溉平原](../../../production/assets/scenery/p02/irrigation_panorama.webp)。[林线母图](coppice_master.webp) 由 OpenAI ImageGen 绘制，原始画布 2172×724。树冠从西向东递降为开阔草甸，运行层加雾并延伸林下土色。独立中景以水平 0.65、垂直 0.55 的倍率跟随真实相机。 |
| 坡腰与路桩 | 坡腰悬着与冻结版「倒钟田垄」同款的[小风铃](../../../production/assets/scenery/plains_trail/hanging_chime.png)，按原生 37×57 尺寸站在中段草肩。箱龛上方与上口对岸的小桩，来自[果园围栏](../../../production/assets/scenery/plains_trail/orchard_fence.png)带有草脚的一截。草沿与落脚点由区域 32 像素、47 邻接 TileSet 绘制。 |
| 山脊检修板 | 冻结根工程[检修踏板绘制](../../../game/presentation/world/plains_v07/plains_timber_surface.gd)所用的[旧磨坊木面](../../../assets/plains_v07/native/mill_walkway.png)。保留锯口和中央木纹的原像素尺度，删去内部四行。P06 的接板使用完整 137×12 木面，P05 取其东侧 80×12，西端压在草肩上。接板下方的承重木梁取自同组原生 [mill_beam_segment](../../../assets/plains_v07/native/mill_beam_segment.png)。中央山肩后的退进土岸复用 P04 草岸剖面母图，纹理与近处可站面分层。 |
| 西侧林口 | 窄林带沿西侧真实根脚收进，与 F01 共用[历史 F01 林冠](../../../production/assets/world_elements/forest_stage/thorn_forest_v2.png)；林冠边缘保留本房林线母图的透明叶簇；林下只将近岸一段沉积土与树根接至低路，土色取 [P04 草岸剖面母图](../P04/earth_section_master.webp)，巡虫前方保留透光。近处种荚保留[原生荚壳](../../../production/assets/scenery/forest/thorn_forest_v2_seed_pods.png)的绿色冷光。 |
| F01 前庭 | 参照完整森林正式版本 `24e5957206d3e966e7c7a9e98ce4982fb28c2a8b` 的 `production/rooms/world/F01.json`。原房的蓝绿林冠、[old_trunk](../../../production/assets/scenery/forest/old_trunk.png) 与 [forest_detail](../../../production/assets/scenery/forest/forest_detail.png) 按原生比例布置。树皮在实体后仅露出窄条，两处根须立于真实草面，中央保留青绿雾光。 |

## 重建与实走

从仓库根目录运行。原生 Godot 专项使用正式宿主，从新角色在 P01 取枪开始，接入 P04 西端，实际检查三对门、两类路线、荆棘与巡虫、上口落脚与回程、零钱和爬墙回访。录像入口采用触屏按键，保存关键帧与正常相机整段回放。[制作脚本](build.py) · [触控路线](play.gd) · [专项](../../../production/tests/plains_p05.gd)

```sh
python3 art/rooms/P05/build.py
bash tools/godot.sh --headless --path production --editor --import
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 -s res://tests/plains_p05.gd
bash art/rooms/plains_intro/record.sh P05 /tmp/plains-room-review
```
