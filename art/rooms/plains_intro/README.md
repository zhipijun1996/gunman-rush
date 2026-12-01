# 平原起步区的邻房接收段

v38 主路从 P01–P04 延伸至 P05。P16、P19、P20、P17 为可完整探索并返回的支路房。P05 西面接 F01 森林前庭，上面接 P06 镇路，两端目前开放至接收段。[支路与复录](../../../docs/project/worklines/room_rebuild/scope.md)

| 邻房 | 连接 | 落脚与返回 |
| --- | --- | --- |
| F08 | P01 西门 d223 | 林侧东门面 x=600，脚面 y=1140。门闩在 F08 一侧，开栅后两侧共享通行状态。 |
| P05 | P04 西口 d004 | 从东侧进入林缘门台，回头可沿原路返旧路。 |
| P13 | P03 东门 d017 | 岩脊西门面 x=0，脚面 y=768，与东龛双向相接。 |

接收门台的实际地形与区域材质见[接收段文档](../../../production/rooms/world/receivers)。旧版沟谷远墙、P13 的拼接方法与原始坐标随 [v27 制作记录](https://github.com/zhipijun1996/gunman-rush/blob/24e5957206d3e966e7c7a9e98ce4982fb28c2a8b/art/rooms/plains_intro/README.md)保存。

## 林缘栅门

d223 两侧共用栅门。四根错高立木及两根横档来自平原风铃门柱，铰件与横闩取自鸣钟闸图集，苔根裁自森林倒木。开门后木桩留在原位，门扇转向侧面。[木料原图](../../../production/assets/plains_v3/windchime_gate_beam.png) · [铰件原图](../../../production/assets/mechanisms/bell_gate/bell_gate.png) · [苔根原图](../../../production/assets/world_elements/forest_stage/thorn_forest_v2_thorn_log.png)

[门桩](../../../production/rooms/world/p02_connections/forest_gate_post.png) · [门扇](../../../production/rooms/world/p02_connections/forest_gate_leaf.png) · [绘制、互动与碰撞](../../../production/rooms/world/world_shortcut_gate.gd)

P03 的主路复拍从 P02 进入下谷，搭货斗、换风井，最后从西上口到 P04。W 回访从同一片沟底进东龛。P04 的主路复拍经过可转桥轴、齿轮平台；另一条从断桥下到 P17。两房分别提供原生全景和可复跑的触控短片。[沟谷升坡](../P03/README.md) · [折返旧路](../P04/README.md)

## v29 实机评审

v29 的构图、地形与当时的原速证据保留于旧版记录。[三房成片与构图复现](v29/README.md)

## 物品取得与排水渠复录

运行 `bash art/rooms/plains_intro/record_grants.sh P16 输出目录` 可录生命碎片从拾取到恢复行走的全过程。将参数换为 `P19` 可录从 P02 东井经上下两处巡逻、反冲越堰、下探 P20 与原路返回，同时导出两房的原生全图。每次复录会创建独立存档。

`SHOP` 在内容测试房装配 N02 的正式矿务收购员·铜眼、商品与商店界面。测试角色已有 W、H、D 和 145 金币，经触控购买 140 金币的共鸣碎片 RES04，离开后再次查看余款及售罄状态。来源清单记录测试房、目录商品和实际使用的资源。[复录脚本](record_grants.sh)
