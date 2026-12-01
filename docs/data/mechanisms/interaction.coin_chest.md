# 金币宝箱

区域机关库的公共交互物。玩家站到箱旁，按互动开启。小型木箱装 1–9 枚金币，中型加固箱装 10–39 枚，大型镶金箱装 40 枚以上。开盖时金币从箱口分束弹出；金额越高，抛撒越高、越宽。每枚实体随地形反弹，角色靠近后按面值入账。[机关目录](../world_objects.md) · [外观和运动](../../../production/game/presentation/effects/art/coin_chest_sprite.gd)

### 放置与来源

通过机关库放置 `interaction.coin_chest`。将 `position` 对齐站在台面上的角色中心，箱脚位于其下 18 世界单位。小、中、大箱的绘制宽度分别为 50、59、68 世界单位，出币点分别在箱脚上方 22、27、31 世界单位。箱旁要有容纳角色、开盖和落币的实地。箱内金额采用一种来源。

| 来源 | 实例参数 | 收据归属 |
| --- | --- | --- |
| 本房独立宝箱 | `amount` 设为正整数；默认 5。 | 本房与实例的稳定 ID。 |
| 世界地图金币 | `cache_id` 填本房的 `coin_caches` ID，`amount` 设为 0。 | 世界配置决定金额、资格、永久收入 ID；已调查的旧钱袋或散币在存档中显示为空箱。 |
| 已登记的本房金币行动 | `action_id` 指向本房一次性的 `type: coin_chest` 行动，`amount` 设为 0。 | 行动持有正整数金额及可选的承重平台 `support_id`，保留其既有行动和收入收据。 |

互动要求角色在本 section 落稳、与箱子同层并处于半径内。指定承重台时必须踩在这块实体上；通用地面允许在斜坡和实体多边形上放置。开盖时一次性保存开启凭据与各金币的面值及位置。存档写入失败时可以重新互动。成功后空箱保持开启，离房或读档仍可拾取原有金币。拾取写入失败，金币留待再次接触。敌人死亡掉落沿用其物种与战斗档案。

[Definition](../../../production/config/world_elements/definitions/interaction.coin_chest.json) · [字段合同](../../../production/config/world_elements/behaviors/WorldCoinChest.json) · [游戏消费者](../../../production/game/world/components/world_coin_chest.gd)
