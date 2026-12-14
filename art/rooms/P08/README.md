# P08 钟外小镇

[三孔桥重做候选与试玩方式](mill/README.md)另列。下文记录正式绑定房。

从 P07 清场后穿过 d007，首先到达西驿的站钟与充电站。沿街向东可到市厅上廊的米拉铃铺。铃铺下方的长桌院与上街共用一座木构市厅。玩家可以从木廊穿下到院内，在阶脚向右平推去长桌，或向右上推摇杆选阶回街。上站升降廊和旧院花阶分别通向屋顶与镇南。正式房源采用 v45 的 2850 × 1750 世界单位房界。[房间数据](../../../production/rooms/world/P08.json) · [区域施工范围](../../../docs/project/worklines/room_rebuild/scope.md)

## 门与生活服务

| 路口 | 本房固定门线 | 通行规则 |
| --- | --- | --- |
| 西驿 d007 | x0，y600–1000 | 接 P07 东驿院。P07 战斗胜利已确认后可往返。 |
| 东街 d008 | x2850，y650–1050 | 接 P09 西门。首次必须在 P09 侧开闩，之后双方通行。 |
| 上站升降廊 d016 | y0，x825–1175 | 与米拉交谈后，可经北门去 P12，从观景台右侧进 Z01 世界钟心塔底。 |
| 镇下旧院 d400 | y1750，x825–1175 | 需米拉对话和 Z01 现场调查两项记录。资格不足时落回井肩安全台并给出下一步。满足两项后沿旧院花阶下行到 P21。 |

西驿门外的站钟登记传送站，屋内的充电站可恢复生命、登记复苏和装配。米拉铃铺里能找本人交谈和买工具。听完她辨认「七型」、讲述钟心异变、托付疏通风车院的三段话，才取得通往屋顶与镇下的资格。逛店、读街道路牌各自独立。米拉的发光灯需 240 币，净化滤芯需 360 币。东街留给诺拉的精密台与齿轮柜，武器与攻击类器件归工城。莱昂、艾达与获救的杜兰按世界进度回镇，长桌和小工作台是他们返镇后能被找到的地方。

P09 东街门由外侧开闩，P12 连接塔底和屋脊，P21 承担巡航机首战。现有存档可在正式 P08 或 P07 经 d007 继续，保留驿院通关、枪、金币与原休息点。[原生存档回归](../../../production/tests/world_reviewed_plains_saves.gd)

## 两扇建筑门

西驿休息室和米拉铃铺各有一扇街门。玩家走近后按互动入室，再沿左门回到原来那家店外。西驿室内可在充电站设定复苏点；铃铺沿用街面同一份剧情、库存与购货收据。地图把室内的玩家标在所属建筑的街门位置。

两间内室从已采用的灯市外立面另绘。西驿以冷色高窗、挂衣、矮凳和暖炉组织休息空间；铃铺用悬钟与红篷标记柜台。绘制时拉远取景，将高处留给梁架和储物，按真实角色校准街门、座面与柜台的高度。原画与街景原画一起收入 [source](source/)，[烘焙脚本](bake.py) 将门槛和地面配准到室内碰撞。室外院阶的近侧木栏从原景片分层，在人物之前绘制。

通过 [室内实走检查](../../../production/tests/plains_p08_interiors.gd) 可复验两扇街门、屋内服务、原门返回与继续游戏。

## 可编辑美术与复测

上街 y868、长桌院 y1060 和旧院井肩 y1677 的实体地面使用风铃平原的 `windchime_plains` TileSet。街道两侧的草冠和岩层由碰撞轮廓生成，铃铺木柱落在草冠处。两处可以向下穿过的木板开口沿用木色，屋顶廊架和旧院花阶保留原有通行方式。井肩只有一处，右侧接岸，左侧通往 d400。去镇下前要先找米拉，再去钟心塔底调查。

西驿、米拉铃铺、观景升降架、东侧工坊与院阶各自独立摆放。果园和屋宇之间的[谷地薄雾](../../../production/assets/scenery/p08/valley_air.tres)压低远景对比，留下西驿的窗光和铃铺的红篷。[原画](source/) · [裁切与配准脚本](bake.py) · [运行时景片](../../../production/assets/scenery/p08/)

在项目根目录运行 `python3 art/rooms/P08/bake.py` 可从原画重建景片。运行 `bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p08.gd`，可复验从驿院进镇、敲站钟、与米拉对话、下到长桌院、从旧院花阶往返 P21、沿楼梯步行回街，以及经上站升降廊往返 P12 的触控路线。

西驿下层原画窗下用[壁面修补片](source/west_station_wall_patch.webp)清出空间。修补片以现行室内原画为参考生成，在房内 (438,347) 配准。Godot 的共用充电座、复活位置和恢复反馈使用原有西驿服务锚点 (504,366)。[西驿充电和 P21 复活实录](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/#P21)

## v45 小镇实机复核

[完整房间 2850 × 1750](review/town.webp) · [整图机位](review/overview.log) · [西驿门](review/west-door.jpg) · [铃铺门](review/mira-door.jpg) · [长桌院](review/court.jpg) · [井肩](review/landing.jpg)

- [沿街走到工坊，再穿过木廊到院里](review/street.mp4)。观察两扇门的互动提示、木柱脚下的草边和可下穿的木板。
- [沿花阶下到井口](review/well.mp4)。本次角色尚未与米拉交谈，落入井口后收到去铃铺的提示，回到井肩。[实机路线记录](review/capture.log)
- [通路回归](review/route.log)另测已完成调查时往返 P21 和 P12。[室内回归](review/interiors.log)覆盖西驿休息、铃铺交谈与原门返回。
- [旧版存档回归](review/migration.log)分别用原街景和首次接入平原地形的两个版本建立原生 P08 存档，再从现行房源继续。核对进入位置、金币、收据、剧情与休息记录，确认继续游戏未改写原存档。
- 井肩踏面保持水平，右侧岩壁在踏面下向外延伸，三条斜边均陡于玩家的可站立角度。[全房碰撞检查记录](review/standing.log)覆盖 29 间房和 60 个到达点。使用 [authored_world_rooms.gd](../../../production/tests/authored_world_rooms.gd)，检测玩家实际可以站立的边。

在项目根目录复测。整图脚本沿用旧版本的文件名，载入当前正式房源。整图与录像需要可用的图形显示。

```bash
out=$(mktemp -d)
for rev in 70fad2c 43f617d
do
  git show "$rev":production/rooms/world/P08.json > "$out/previous.json"
  bash tools/godot.sh --headless --path production --fixed-fps 60 --script "$PWD/art/rooms/P08/review/migration.gd" -- "$out/previous.json"
done
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/authored_world_rooms.gd
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p08_interiors.gd
bash tools/godot.sh --path production --audio-driver Dummy --fixed-fps 60 --script res://tests/v43_first_overview.gd -- P08 "$out/town.png"
for clip in street well
do
  mkdir -p "$out/$clip"
  bash tools/godot.sh --path production --audio-driver Dummy --fixed-fps 60 --resolution 960x540 --script "$PWD/art/rooms/P08/review/capture.gd" -- --frames="$out/$clip" --clip="$clip"
  ffmpeg -framerate 30 -i "$out/$clip/%04d.jpg" -c:v libx264 -crf 26 -maxrate 1650k -bufsize 1700k -threads 2 -pix_fmt yuv420p -movflags +faststart "$out/$clip.mp4"
done
```
