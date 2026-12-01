# 砌体机关门

门闭合时提供实体碰撞。接收开启信号后隐藏门体并放开通行；关门前检查玩家是否占用门区。恢复已开启状态时保持通路畅通。

`appearance` 默认为 `inherit`，从所属区域清单的 `gate.masonry.material` 选择门体的 TileSet。实例可显式指定注册材质。未指定区域时使用磨坊砌体。开关状态、端口和碰撞尺寸由同一行为持有。

信号门由输入控制。房内单向门按左、右、上、下标出允许进入的一侧，玩家全身离开后按配置延迟关闭。对侧可连接独立开门机关。关门时使用门体与玩家实际碰撞形状检查占用。限时风铃等待可安全关闭后一起释放，允许玩家留在门中再离开。

封场时，遭遇直接复用两扇信号门。入口在角色完整落入触发区后关闭，波间保持闭合，末波清场后两门打开。胜利收据和世界门口的通行条件由遭遇与地图持有。[房间制作](../../bible/room_authoring.md)

[完整合同](../失序之钟_基本机关库.md#c02) · [行为与字段合同](../../../production/config/world_elements/behaviors/WorldElementGate.json)。输入 set_active (bool)

[版本和默认参数](../../../production/config/world_elements/definitions/gate.masonry.json) · [机关目录](../world_objects.md)

闭合时，横向锁片沿门高排列，侧轨和卷扬箱界定洞口。开门立即露出通道，齿轮转动、配重下降，侧边锁舌上收；关门时配重回升。区域砌体仍由 `appearance` 选择。 [美术来源](../../../art/mechanisms/bell_gate/sources.json)

门叶采用区域材质条带；束根门沿、石柱门框、绳导轨或铰接机架随区域变化。开门后留下对应的空门框和卷扬机构。
