# 获得非金币物品

玩家拢起双手，把本次收到的物件从胸前举至头顶。双脚锚定在原来的足底，物件以不透明像素的下缘落在掌心。字幕沿用事务实际发放的物品名、等级与数量。没有显示名或只填写内部编号的碎片、容量扣和古堡钥匙使用中文物名。商店按所购买商品选图，任务按取得的具体物证选图。

| 举起的物件 | 图像来源 |
| --- | --- |
| 失步齿轮、生命碎片、共鸣碎片 | [平原原生拾取图集](../../../production/assets/plains_v07/native)的地面首帧 |
| 装备和装备强化 | [装备目录](../../../production/game/equipment/equipment_catalog.gd)中该件装备的图标 |
| 初始脉冲枪、反冲炸弹、影步手里剑及六件工坊武器 | [开场地枪](../../../production/rooms/world/p01_waking.gd)、[三连机关枪原图和实战武器图集](../../../production/assets/actor_actions) |
| 共鸣脉冲与四种移动能力 | [实物振膜](../../../production/assets/world_traversal/native/pulse_diaphragm.png)，以及四件独立的攀爪、钩索、跳靴和反冲护具 |
| 随身补给 | 原生平原音符、生命与共鸣美术，以及独立的时能沙漏 |
| 成长收藏、分支材料与工坊强化 | 容量扣、恒时合金、技能芯及六件分支零件。已安装的强化用对应的合金或技能芯表示 |
| 任务物证 | 港口饭铃刻线拓片、矿班撤离条、根碗水痕拓片、交班接线片，以及旅人怀钟任务的五种材料，各有独立美术 |
| 贵重物品及终章回礼 | 古堡钥匙、旅人怀钟，以及封面嵌齿轮的工作簿 |

[表现组件](../../../production/game/presentation/world/world_acquisition_presentation.gd)负责人物、手持物与中文字幕。原创钟琴乐句为 44.1 kHz 单声道，长 1.64 秒，由四个上行钟击接收束和弦。乐句在演出开始时使用会话 SFX 声部，随挂起暂停，提前退出会释放声部。

## 重建与验证

运行 `python3 art/objects/major_acquisition/build.py`，从本目录的无损透明母图重建原生持物图、腕部对齐所用的可见像素范围与音频。母图由 OpenAI ImageGen 为这套动作与物件绘制。信使使用[正式待机姿势](../../../production/assets/player_presentation_01/wake_wall/generated/live-idle-reference.png)作人物参考，两帧按照相同比例缩至约 45 个世界单位高。`workshop.webp`、`quests.webp`、`keepsakes.webp` 的启用图像编为 32 像素物件。最后一张母图中的钟座核心与绷带草案仅留在来源文件。

[表现回归](../../../production/tests/acquisition_presentation.gd)从当前锁包枚举发放的收藏、任务物与全部商店商品，连同四类资源、武器分支、强化和自定义图检查。受控采样还检查双手举物、声部挂起和恢复、退出后恢复真实身体，以及表现与进度写入独立。
