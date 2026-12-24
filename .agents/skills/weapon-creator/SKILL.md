---
name: weapon-creator
description: 新增武器、升级分支或整套攻击行为。
---

# 游戏装备与战斗反馈

## 适用任务

按派单范围处理游戏装备、升级分支和角色移动反馈。永久成长归材料与 NPC 事务，遵守当前攻击预算。只核相关游戏数据和消费者，跨系统手感改动交总监判断。

## 操作

1. 从获派分支的输入到表现写清射击方式、运动效果、命中反馈、技能及切换／取消时玩家能感知的结果。
2. 沿 `production/game/combat/weapons/`的 WeaponActionRuntime 和 `production/resources/weapons/` 修改现有实现与参数，明确攻击包、弹体、反冲、伤害、共鸣与冷却的结算。
3. 先验证一段真实游戏输入下的完整动作，再按授权扩展分支。覆盖空发位移、碰撞、命中去重、升级／切换和旧弹体清理。

## 验证与交付

成长改动复查 `production/tests/world_weapon_workshop.gd`，连续动作在实际控制器中验证。交付分支设计、运行定义、资源／反冲轨迹和正常速度音画。

需要设计记录时可用[现有设计卡](../../../docs/project/templates/design.md)，仅填写本次变化。
