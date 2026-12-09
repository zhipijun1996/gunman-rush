---
name: godot-room-art
description: 为失序之钟制作和审查整房空间美术：构图、Underworld像素材质、入口接续、景深、光照与环境运动。新建或重做房间时与 godot-recoil-level-design 共同设计空间和画面，专项美术按实际玩法与镜头施工。
---

# Godot 房间美术

## 适用任务

新建或重做房间时，和[关卡设计](../godot-recoil-level-design/SKILL.md)按[普通房间制作 · 布局与构图](../../../docs/bible/room_authoring.md#布局与构图)共用一张草图。从摆关键地形开始决定画面。专项美术从[按房阶段入口](../../../docs/bible/room_authoring.md#接续与阶段验收)选择 `art`，先看真实来向、当前材质、碰撞与受影响的机位。只有几何或信号的玩法含义改变时补读对应对象和控制器规则。

## 操作

1. **定尺度与选材。** 核对目标房和邻房实际加载的资源、镜头及[视觉圣经](../../../docs/bible/visual_bible.md)。首次校准画风见[视觉基准](references/versioned-style-standard.md)及 `assets/approved-five-regions.png`、`approved-tiles-and-props.png`、`current-plains-forest-v2.png`。按角色尺度、像素密度和场所选材；缺件再绘，保留源图、提示词、裁切、锚点及哈希。
2. **先做体量。** 和关卡一起在玩家尺度的无字图上决定主岩体或建筑结构、下一落脚点及危险边界，再补短台。先遮掉纹理和道具，从入口看哪里收紧、哪里展开、主岩体两侧是否夹出无用途的细槽。再逐段确定哪些落脚属于连续岩岸，哪些需要脱离主体。让宽岸、短唇与留空对应起跳、瞄准或落稳的空间。地形使用[区域 TileSet](../../../docs/bible/terrain_materials.md#材质与区域)，水平草冠与可站面吻合。独立悬台可保留；基座、根部与真正承托物对齐。按需使用[房间简报](assets/room-brief.template.json)。
3. **定保护区域。** 标出主角、敌情、互动、落点、门台和预警需要保留的轮廓。独立悬台允许背景留空。固定地刺统一用 `hazard.spikes`，从承托地形 TileSet 的[同条材质定义](../../../docs/bible/terrain_materials.md#表面)取刺片，刺根与危险边共用几何。真实承托和其他附着处检查贴合；纯装饰不引入碰撞或假踏面。

## 验证与交付

审图先收起作者标注，按[草图复核与退稿](../../../docs/bible/room_authoring.md#草图复核与退稿)看整图、普通镜头与同批房间，再用房源定位疑点。按房间记录的重点区段审图。开关要看实际渲染的可见底边与地面的接触。支架要看固定端与岩壁或地面如何连接。吊篮要沿着悬挂件看到车体，并在两端分别停帧确认。交互和通关记录只证明动作可以完成，美术项还要审对应区段的实机画面。

整图看材质和构图；正常镜头比较地形单层与完整景物，看每段可行面及接缝。移动中观察漂根、露底、过门亮度和运动遮挡。光照有可读的来源，角色、敌人预警和危险在运动中都能辨认。几何改变后重看附着物、危险和相邻门口，复验受影响的身体净空、弹道、钩挂、恢复与进出房。记录当前素材与房源版本，提供无字整图、正常镜头及覆盖问题的原速证据。首访隐藏与假出口按[统一审看表](../../../docs/bible/room_authoring.md#布局与构图)实走。

| 遇到的问题 | 再读 |
| --- | --- |
| 坐标、入口、图层、灯光或风的实现 | [Godot组装](references/godot-assembly.md) |
| 新绘、裁切、原生烘焙及来源 | [素材合同](references/asset-contract.md) |
| 复用验证、粒子感知检查 | [质量与复用](references/quality-and-reuse.md) |
| 47邻接地形 | [地形方法](references/autotile-47.md) |
| 恢复素材包或迁移环境 | [Cloud接续](references/cloud-portability.md)、[导入](references/cloud-import.md) |
| 区域素材选择 | `references/region-catalog.json` |

参考文件中的样例参数与旧实验仅用于对应实现；正式项目以当前消费者和配置为准，不照搬为默认，也不从历史“通过”继承本房结论。
