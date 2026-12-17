---
name: godot-room-art
description: 为选定房间制作 Godot 环境美术、地形、灯光和运动，按实际游戏镜头核查附着与可读性。
---

# Godot 房间美术

## 适用任务

合流与实装。接收选定几何、玩家尺度、保护区域和美术方向。按需填[房间简报](assets/room-brief.template.json)。新房按[已选画风](../../../docs/bible/dawn_style.md)对照本次指定机位。[旧版基准](references/versioned-style-standard.md)与素材包仅供相应版本复用或复现。首轮独立美术构思交给 art-director。

## 操作

1. 在真实来向比较地形单层和完整景物。按当前碰撞核对水平踏面、草冠、门台与身体净空。以主角、敌情、互动、预警和 HUD 同屏可读为准。独立悬台允许留空，纯装饰避免假踏面，不引入碰撞。
2. 选材按实际角色密度、采样和宿主。查开关可见底边、柱脚和支架固定端是否贴合，吊篮悬挂沿车体全程检查。固定地刺用 `hazard.spikes` 从承托地形 TileSet 的[同条材质定义](../../../docs/bible/terrain_materials.md#表面)取刺片，刺根与危险边共用几何。
3. 在最易误读的移动片段先合一屏。检查远近层视差、露底、接缝、受光、过门亮度和提示遮挡。若脚底、面具或预警消失，逐层关掉前景、光影或粒子找原因，先收弱抢眼处。几何变化交回关卡与工程，复查受影响的附着、弹道、钩挂、进出房和恢复。缺件保留源图、许可、提示词、裁切、锚点与哈希。

## 验证与交付

按房源和素材版本交可放大的无字整图、正常镜头与原速运动证据。手机页先给整图，再按问题区段附机位和视频。实装画面来自当前消费者，交互通关与美术审查分别记录。只查实际涉及的参考。

| 遇到的问题 | 再读 |
| --- | --- |
| 当前工程的视觉与地形定义 | [视觉规范](../../../docs/bible/visual_bible.md)、[区域材质](../../../docs/bible/terrain_materials.md#材质与区域) |
| 送审与返工 | [草图复核](../../../docs/bible/room_authoring.md#草图复核与退稿)、[阶段验收](../../../docs/bible/room_authoring.md#接续与阶段验收) |
| 新区入口的第一印象、双向门廊和视差接续 | [跨区入口美术设计](../../../docs/bible/region_entrances.md) |
| 坐标、入口、图层、灯光或风的实现 | [Godot组装](references/godot-assembly.md) |
| 新绘、裁切、原生烘焙及来源 | [素材合同](references/asset-contract.md) |
| 复用验证、粒子感知检查 | [质量与复用](references/quality-and-reuse.md) |
| 47邻接地形 | [地形方法](references/autotile-47.md) |
| 恢复素材包或迁移环境 | [Cloud接续](references/cloud-portability.md)、[导入](references/cloud-import.md) |
| 区域素材选择 | `references/region-catalog.json` |

参考文件中的样例参数与旧实验仅用于对应实现；正式项目以当前消费者和配置为准，不照搬为默认，也不从历史“通过”继承本房结论。
