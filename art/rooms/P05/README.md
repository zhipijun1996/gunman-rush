# P05 林缘低口

从 P04 向西进房，最先遇到的是草冠驿路的尽头。隔着缺口能看见较高的草阶和山风里的铜铃。沿这条路使用普通跳爬高，到铜铃处折向东，在最后一层再向西跃入上方的 P06。也可以从驿路尽头直接走下，沿连续的西侧低路向树根和冷光去。两条路都允许原路返回。[正式房源](../../../production/rooms/world/P05.json)

西边的门可在取得爬墙前通过。F01 接收段留出一段安全前庭，角色可以走到根墙脚下，同时看见树根后较高的实台。普通跳加初始枪反冲不足以越过这面墙；携带 G08 的爬墙能力回访时，可以蹬墙登上根脊，再落到后侧踏面。P06 的接收段仅连接平原道路的下井口。[森林前庭](../../../production/rooms/world/receivers/F01.json) · [坡腰接台](../../../production/rooms/world/receivers/P06.json)

## 路桩边的六枚金币

从观察台回头向东，顺下一阶进入驿路背面的凹处。小踏台对面能看见旧路石和实体宝箱。落到浅沟可以跳回起步台重试；在箱边站稳后按互动键放出六枚可拾取的金币。主路上方和浅沟底都无法隔着地面开箱。箱子使用 v38 的一次性收入身份 `scatter22_P05`，休息或重访都保留收据。

## 构图与素材来源

东路与 P04 共用灌溉田野的天际。独立中景沿西侧林冠逐渐退向东侧矮草丘，在镜头移动时按横向 0.65、纵向 0.55 的倍率产生景深。西口林道中，低处的树根和种荚接在实际地面；东面的箱龛由固定土壁挡住远田，旧路桩立在箱旁。地形草面采用风铃平原 32 像素、47 邻接的原生地形。两段登高的实木踏面各有支承，上层西端压在真实山肩，下层的木脚扎进折返草台，骑在木面上的短柱托住上层东端。角色可以从这些支架前方穿行。

| 画件 | 原图与处理 |
| --- | --- |
| 田野与独立林线 | 远田取自[P02 灌溉平原](../../../production/assets/scenery/p02/irrigation_panorama.webp)。本房母图 [coppice_master.webp](coppice_master.webp) 由 OpenAI ImageGen 绘制，原始画布 2172×724。画面要求西部林冠自成完整轮廓，向东递降为开阔草甸。运行层适度加雾，林下延至最低机位。 |
| 坡腰铃与箱龛石桩 | [平原原生图集](../../../art/world-art-v2/assets/pixel/v2)的 `windchime_plains_v2_bell_wheel.png` 与 `windchime_plains_v2_road_marker.png` 按原尺寸放置。箱后的暗土从[平原沉积壁](../../../production/assets/scenery/p20/silt_inner_wall.webp)截取。 |
| 上路踏面支承 | 两层均取自[平原旧磨坊木架](../../../production/assets/scenery/plains_trail/mill_timber_bent.png)。下层主柱与向东倾的副脚扎在折返草台，短斜撑将挑梁的重力传回立柱；上层使用同源榫柱与斜托。两层板面由 `platform.beam` 实体绘制。 |
| 西口和 F01 根墙 | 林影、盘根、种荚来自[正式森林](../../../production/assets/scenery/forest)。种荚受光偏冷，保留树皮和苔面原色。墙体从[森林原生枝干母图](../thorn_forest/branch_construction_source.webp)取整块树皮，按真实墙脚、外壁与两段顶缘重新映射。根脚嵌入前庭地面，可通行区域保持净空。 |

## 复验

`python3 art/rooms/P05/build.py` 可从母图重建运行资产。[景片制作](build.py) · [正式触控路线](play.gd) · [原生检验](../../../production/tests/plains_p05.gd)

从仓库根目录运行以下命令。专项在 P01 按正常输入拿枪，由正式宿主接续至 P04 西侧出发点，使用虚拟触屏实际穿过三对门，核对首访、根墙、两处开箱反例、六币实物和回到 P04。

```sh
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 -s res://tests/plains_p05.gd
bash art/rooms/plains_intro/record.sh P05 /tmp/plains-room-review
```
