# P01 风铃坡起点

出生点左侧是林缘低台，右侧是一道缓岸和通往 P02 的低田。回头走下两级田阶，即可从平原侧看到西门的横闩和后方的荆棘老树。林缘捷径由 F08 一侧开启。门号、方向、房间边界和开门状态取自锁定世界与正式房间。[房间实例](../../../production/rooms/world/P01.json)

首次进入时，角色倒在出生地的草面上，约 1.69 秒后自行坐起、站稳。地上的枪在出生点右侧 75 个世界单位。靠近后按 ↑ / W，或点触屏的「互动」拾取。游戏仅在拾取成功后启用瞄准释放的射击与反冲。醒来、拾取分别写入普通房进度，在两者之间离开、死亡或读档都可以回来捡枪。

试枪架钉在草沟西岸。风旗和木梁标出离地 168 个世界单位的台面。从架下普通起跳会落回草地；同一点起跳后向下开枪，反冲足以穿过台板再落稳。按互动开箱后，沿架面走动即可拾足五枚金币。[木台与宝箱回归](../../../production/tests/p01_loft_chest.gd)

从架上朝东看，可以同时看见角色、沟口和对岸第一段草冠。从架沿向右普通跳，首次接地就在东岸，省去了从沟底重新爬上的一步。若提前走落，宽平的干沟会接住角色；沟底普通跳上东岸，就和从架上跨来的玩家走上同一段通向 P02 的田埂。没捡枪也能这样通过。回程可以从东岸走下干沟，沿西侧缓岸回到枪旁。沟底脚面在 y576，东岸脚面在 y504，整段没有伤害区。[实机路线回归](../../../production/tests/p01_opening.gd) · [上下游连续游玩](../../../production/tests/plains_intro_rooms.gd)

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

从仓库根目录运行以下命令可重建房间独立画件。试枪架的站立面由普通房现成木平台实例负责，木架画件提供承重构造。

```sh
python3 art/rooms/P01/build_scenery.py
```
