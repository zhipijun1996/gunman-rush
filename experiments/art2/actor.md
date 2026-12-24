# A2 的正式主角

装配依据为 `production/rooms/ordinary_room_session.gd` 中的普通房间玩家初始化。Space2 已经实例化 `game/player/player.tscn`，A2 复用这个 PlayerMotor 及其 Controller。先建立同房间的 PlayerWeaponFeelAudioV2，再经 `PlayerPresentationRuntime.make_body(..., "PlayerBody")` 和 `attach` 取得默认 courier、MotionFeel 与 WeaponFeel。身体脚本是正式入口默认的 `game/player/presentation/motion_visual.gd`，类名保留了 Candidate 一词。

房间继续运行原物理、输入、权限、机关与镜头。旧画布单独隐藏。保留被隐藏的 CourierVisual 供正式挂点读取，按普通房间停用 PlayerVisualAdapter 的逐帧处理。断开 art0 标记的开火绘制回调，避免它把真实弹体隐藏。身体在原玩家节点下以世界 Z15 绘制，正式瞄准引导、弹道和反馈在 Z16。A2 光照以每帧的 `s.hero_light` 赋值给身体的 `self_modulate`，保留受伤闪烁等原始 `modulate`，不叠加普通房间的环境提灯。

| 条件 | 正式动作与来源 |
| --- | --- |
| 静止、下落 | motion_v1 的 motion_source.png 原帧，按原时间播放 |
| 奔跑 | player_animation/run_sheet.png，按实走距离推进步幅。朝向优先读取普通移动速度，静止时保留最后方向，后坐方向独立 |
| 跳起、落地 | states_sheet.png。接受跳跃和着地信号后更新尘粒，重落由原下落高度、速度及恢复时间判定 |
| 反冲、瞄准 | 保持正式身体动作，原挂点与 WeaponFeel 处理闪光、后坐和飞行轨迹 |
| 附墙、钩索 | 授权及接触由原 TraversalAbility 判定。附墙使用 wake_wall 原帧，钩索由正式身体调用 PlayerFeedback.draw_grapple |
| 受伤、死亡、复位 | 由正式健康状态和会话变化驱动。退出房间停控与死亡分开，暂停沿用原节点处理模式 |

`present` 不写入位置、速度、朝向、动画时钟或碰撞。原碰撞矩形 24×36，身体站高 44，脚底锚点为玩家中心向下 18 世界单位。跨入口复位、装备授予、动作中断和恢复均由 Space2 及正式控制器负责。

## 核对

在 `RenderingServer.frame_post_draw` 读取 `evidence()`。正式身体在绘制时才写入最终的 `state` 与 `frame`，`base_state` 是基础状态，`action` 是独立的 Traversal 状态。`formal` 同时核对活动身体、MotionFeel 和 WeaponFeel 挂点。检查 `visible` 为真、`marker_visible` 为假、`foot_world - motor` 为 (0,18)，并以原 pilot CSV 全行对照玩家轨迹。默认 rescue 路线没有授予墙爬和钩索，不能用这条路线推断这些动作或死亡、受伤已经实测。
