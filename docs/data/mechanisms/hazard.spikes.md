# 附着尖刺

把有朝向的危险边贴到支撑实体。设置 host_id 时会核对接触面；贴图和伤害应沿同一段 bounds。上下左右四种朝向均以同一段危险包络裁切贴图，根部只在支撑实体内绘制。

固定夹座按每段针床的实际根部裁切，朝下和侧向布置也不会盖住对面的安全落脚点。

尖刺图集和 TileSet 在同一条[地形材质定义](../../../production/config/terrain_materials.json)中登记。运行时从刺根接触的实际材质取图，局部涂层参与选择。

[行为与字段合同](../../../production/config/world_elements/behaviors/array_spike_strips.json)

[版本和默认参数](../../../production/config/world_elements/definitions/hazard.spikes.json) · [机关目录](../world_objects.md)
