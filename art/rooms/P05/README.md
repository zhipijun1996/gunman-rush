# P05 林缘低口

从 P04 向西进入 P05。东侧草冠路的尽头能看到两处落点。上层草台通向坡腰风铃，沿木栈折回即到通往 P06 的上口。落到下方观察台，则可继续向西，经巡虫活动的低路进入森林，或向东回头去拿六枚金币。[正式房源](../../../production/rooms/world/P05.json)

## 高路与森林低口

上路最后一站面朝西侧草肩和东侧承重木檐。净口宽 96，位于 x492 至 x588。普通跳能穿过两者之间的开口，在木檐下起跳会撞梁。抵达 P06，回看能认出左侧同材草土和右侧同一幅短木护岸，沿两者之间的缝可回到 P05 的上层踏面。[坡腰接台](../../../production/rooms/world/receivers/P06.json)

西侧 d222 在获得爬墙前即可通过。F01 前庭的青绿林冠将角色衬在实墙边缘，落地后可同时看见草沿、墙脚和根后踏面。初始枪的反冲不足以越过整面墙；携带 G08 的爬墙能力回访时，可以沿同一实壁上攀，落在后侧苔脊。[森林前庭](../../../production/rooms/world/receivers/F01.json)

## 路桩边的六枚金币

小木桩长在东侧草路顶上。由路背绕入后，从肩台朝箱子跳过沟底的一束荆棘。实体箱的锁扣和脚座露在草台上，后面可以望见远田。站在箱边互动，可拾取六枚金币。主路上方和浅沟底都不能隔着地面开箱；存档使用 v38 的一次性收入身份 `scatter22_P05`。

## 构图与素材

| 画件 | 原图与落点 |
| --- | --- |
| 田野、林线 | 远田与 P04 同源，采用 [P02 灌溉平原](../../../production/assets/scenery/p02/irrigation_panorama.webp)。[林线母图](coppice_master.webp) 由 OpenAI ImageGen 绘制，原始画布 2172×724。树冠从西向东递降为开阔草甸，运行层加雾并延伸林下土色。独立中景以水平 0.65、垂直 0.55 的倍率跟随真实相机。 |
| 坡腰与路桩 | 风铃取自[平原原生图集](../../world-art-v2/assets/pixel/v2/windchime_plains_v2_bell_wheel.png)。箱龛上方与上口对岸的小桩，来自[果园围栏](../../../production/assets/scenery/plains_trail/orchard_fence.png)带有草脚的一截。草沿与落脚点由区域 32 像素、47 邻接 TileSet 绘制。 |
| 棚架与双侧山口 | 两层踏板与山口右侧真实榫柱均采用[平原旧磨坊木架](../../../production/assets/scenery/plains_trail/mill_timber_bent.png)。下层由木脚承到折返草台，上层压住西山肩并向右搭接。东檐的同一段木纹切入 P06 对应的右侧土岸。 |
| 西侧林口 | 窄林带沿西侧真实根脚收进，与 F01 共用[历史 F01 林冠](../../../production/assets/world_elements/forest_stage/thorn_forest_v2.png)；近处种荚保留[原生荚壳](../../../production/assets/scenery/forest/thorn_forest_v2_seed_pods.png)的绿色冷光。 |
| F01 前庭 | 参照完整森林正式版本 `24e5957206d3e966e7c7a9e98ce4982fb28c2a8b` 的 `production/rooms/world/F01.json`。原房的蓝绿林冠、[old_trunk](../../../production/assets/scenery/forest/old_trunk.png) 与 [forest_detail](../../../production/assets/scenery/forest/forest_detail.png) 按原生比例布置。树皮在实体后仅露出窄条，两处根须立于真实草面，中央保留青绿雾光。 |

## 重建与实走

从仓库根目录运行。原生 Godot 专项使用正式宿主，从新角色在 P01 取枪开始，接入 P04 西端，实际检查三对门、两类路线、荆棘与巡虫、井口阻挡、零钱和爬墙回访。录像入口采用触屏按键，保存关键帧与正常相机整段回放。[制作脚本](build.py) · [触控路线](play.gd) · [专项](../../../production/tests/plains_p05.gd)

```sh
python3 art/rooms/P05/build.py
bash tools/godot.sh --headless --path production --editor --import
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 -s res://tests/plains_p05.gd
bash art/rooms/plains_intro/record.sh P05 /tmp/plains-room-review
```
