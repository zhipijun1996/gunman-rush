# P09 工厂收料门素材

[来源图](source.png)由 OpenAI ImageGen 生成，参考 P09 旧版 Godot 整房图的世界像素画法。生成说明为正侧视的封闭工厂剖面。左端要求有独立承重墩、竖直管线和三根排气筒，右向用锯齿采光屋盖、铆接梁和延到画面右沿的开放收料口。门内使用暗部的机构和一盏暖色吊灯，整张图的地面水平、透明、无人物与文字。

`python3 art/rooms/P09/receiving-v2/bake.py` 沿透明度实形裁出来源区间 `(6,16)–(1248,1230)`，按近邻归一到 `976 × 954` 世界像素。从距左端 `658` 像素的 d220 门线分出室外构件与室内续段。室外底锚为 `(1571, 768)`，室内底锚为 `(159, 668)`。两张图在各自的世界 `y` 方向相差 `100`，对应两侧实体地面的高程差。室内续段的右半部过渡到既有的工厂后景，顶边交给 G01 的实体顶棚遮住。室外整段使用风铃平原草面，铆接立柱、吊灯和大梁承担接近工厂时的视觉变化。过 d220 后在室内换为工城砖面。

| 文件 | 尺寸 | SHA-256 |
| --- | --- | --- |
| 源图 | 1254 × 1254 | `b05fe6c20e12cdb7cf775162c7bcb4096d21acee3537acd3aaaa436979de1a7f` |
| [`receiving_facade.webp`](../../../../production/assets/scenery/p09_receiving_v2/receiving_facade.webp) | 658 × 954 | `1523c7ca23fcc8dfd3ed9f4b71510872cda230cf7e8cade808da15e1723f1b8f` |
| [`receiving_bay.webp`](../../../../production/assets/scenery/p09_receiving_v2/receiving_bay.webp) | 318 × 954 | `1e07a3b6efae1e16c8e22091938e003466051e52c3560512e275866bb2111d6f` |
