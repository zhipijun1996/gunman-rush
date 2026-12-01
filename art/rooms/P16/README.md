# P16 低坡藏物

从 P02 的草径下落，角色先站在有天光的井口。向西顺坡便到完整的干台。近端的宝箱与深处的生命碎片分别调查，也可以路过其中一个先取另一个。转身走回受光的井口，原地跳就能回到 P02。短坡两端都有可站稳的平面。

v43 的房间包络为 1250 × 800。d009 的本房轴心是 x=825，脚下干台高程为 133。草口、短坡和两件收藏保持原来的动作距离。草径的发现属于 P02，箱内金额和 HP01 的唯一身份属于世界锁包，接收点和实体地形由 [P16 房源](../../../production/rooms/world/P16.json) 持有。

### 画面与复现

- 区域正式 TileSet 绘制坡面和干台。固定后壁取自 [平原原生土层](../P04/earth_section_master.webp)，其受光范围从实际井口向坡底收窄。井口上缘取自与 P02 相同的[田野全景](../../../production/assets/scenery/p02/irrigation_panorama.webp)。
- 洞顶根须取自[风铃平原草根分层源图](../../../assets/plains_v4/ground/soil_root_bands.png)。烘焙脚本读取房源中的实体土眉，使每丛根须的切边埋在坡顶。输入的采样、色调、大小及挂点见 [bake.py](bake.py)。
- 在仓库根目录运行 `python3 art/rooms/P16/bake.py` 生成本房三张运行贴图。运行 `bash art/rooms/plains_intro/record.sh P16 /tmp/plains-review` 按真实手机触控布局录制首访。录制驱动从正式标题新档拾枪，在 P02 西门内开始实走草径；[房内路线](play.gd) 先开箱拾币，再取碎片，从井口原路回去。
- [无枪往返测试](../../../production/tests/plains_p16.gd) 从 P02 西侧出发，先取碎片再出房，第二次进来开箱拾齐 40 枚金币，检查重复操作、发现和回程生命值。`p02_connections.gd` 另行验证轴心及贴近井口两侧的实际下落与上跳。
