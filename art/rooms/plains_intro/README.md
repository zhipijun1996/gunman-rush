# 平原起步区的邻房接收段

v43 首访主路已接入 P01–P08。P16、P19、P20、P17 可以完整探索并返回。F01、F08、F16、P09、P10、P12、P13、P21 提供邻房接收段，通行资格与来向由锁定地图决定。[逐房施工与路线](../../../docs/project/worklines/room_rebuild/scope.md) · [接收段场景](../../../production/rooms/world/receivers)

## 林缘栅门

d223 两侧共用栅门。四根错高立木及两根横档来自平原风铃门柱，铰件与横闩取自鸣钟闸图集，苔根裁自森林倒木。开门后木桩留在原位，门扇转向侧面。[木料原图](../../../production/assets/plains_v3/windchime_gate_beam.png) · [铰件原图](../../../production/assets/mechanisms/bell_gate/bell_gate.png) · [苔根原图](../../../production/assets/world_elements/forest_stage/thorn_forest_v2_thorn_log.png)

[门桩](../../../production/rooms/world/p02_connections/forest_gate_post.png) · [门扇](../../../production/rooms/world/p02_connections/forest_gate_leaf.png) · [绘制、互动与碰撞](../../../production/rooms/world/world_shortcut_gate.gd)

P03 首访从谷底转入错位风井，壁攀回访可取 TG02。P04 从田路折返挑战 TG01，桥下草岸通 P17。[沟谷升坡](../P03/README.md) · [折返旧路](../P04/README.md)

## v29 实机评审

v29 的构图、地形与当时的原速证据保留于旧版记录。[三房成片与构图复现](v29/README.md)

## 物品取得与排水渠复录

运行 `bash art/rooms/plains_intro/record_grants.sh P16 输出目录` 可录生命碎片从拾取到恢复行走的全过程。将参数换为 `P19` 可录从 P02 东井经上下两处巡逻、反冲越堰、下探 P20 与原路返回，同时导出两房的原生全图。每次复录会创建独立存档。

`SHOP` 在内容测试房装配 N02 的正式矿务收购员·铜眼、商品与商店界面。测试角色已有 W、H、D 和 145 金币，经触控购买 140 金币的共鸣碎片 RES04，离开后再次查看余款及售罄状态。来源清单记录测试房、目录商品和实际使用的资源。[复录脚本](record_grants.sh)
