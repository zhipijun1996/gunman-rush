# 可玩房间

仓库根目录使用 Godot 4.7.2。新检出先执行 `godot --headless --path production --import`。

```sh
godot --path production --script res://game/room_play/run.gd
godot --path production --script res://game/room_play/run.gd -- P02 left view=geometry
godot --headless --path production --fixed-fps 60 --script res://tests/room_play_host.gd
```

首条从 P01 醒来。A/D 移动，空格跳，下加跳穿单向板，W 或 ↑ 互动，鼠标左键瞄准、松开发射，F5 按本房入场状态重试。可指定房号与入口，如 `P03 p04`。已连通 d001、d002，可双向实走。其他外门到达试玩边界后停止。

## 装配一间房

在本目录用 `房号.json` 保存一份本地数据。文件名与 `id` 一致。手操、回放和换景都由 [同一宿主](../../game/room_play/session.gd) 装配。沿用既有键即可，无需另写启动脚本。

- 坐标为房内像素，原点在左上，右、下为正。点写 `[x,y]`，矩形写 `[x,y,w,h]`。`bounds` 限定相机，`entrance` 指定每个入口的身体中心。以 24×36 身体验证落地和净空。
- `solids` 含底壳、门下收口及实体平台，`ledges` 为单向板，`vault` 为顶壳多边形。三者同时供碰撞与绘制。外壳可伸出房界。改动顺序时同步核对 `timber` 中从零起算的实体索引。
- `sides` 每项写 `[门号,门线x,向外符号,登记上沿y,登记下沿y,物理地板y]`，左侧符号为 -1，右侧为 1。`wells` 每项写 `[门号,中心x,门线y,半宽]`，只检测向下穿越。门段不生成实体。双向接通时，在两房的 `links` 用同一门号分别指向 `[对房号,对房入口名]`，例如 P01 的 d001 指向 `["P02","left"]`。
- 敌人和机关共用房内唯一的 `uid`，使用稳定标识符，保留 `player` 与 `none`。移动、换皮时保留原 UID。类型用 `id`，行为用 `variant`，外观用 `skin`。P02 的 `interruptible` 以 `params.patrol` 指定水平范围，P03 的 `fixed_dive` 以 `params.target` 指定受守护的落脚点。复用时查 [变体登记](../../game/room_play/library/encounters.gd)。
- `devices` 通用项用 `id, uid, x, y, params`，按 [支持清单](../../game/room_play/library/devices.gd) 和正式定义校验属性及端口。只提交本次尝试的状态。P01 的 `shot_shutter` 另用 `bounds, closed_on` 绑定射击破坏与初始开闭。

## 换景与复测

[视图入口](../../game/room_play/views/setup.gd) 的 `install_scenery` 挂背景与地表，`install_details` 按 `view` 挂局部动效和共用相机。新增画法在此接收同一份几何，观察角色与组件事件。保留机关、敌人读招与碰撞的归属。`view=geometry` 可单独替换背景与地表，检查承重和门口。

```sh
D=$(mktemp -d)
printf '[[12,"R"],[18,"RJ"],[30,"F",0,1]]' > "$D/keys.json"
godot --headless --path production --fixed-fps 60 --script res://game/room_play/run.gd -- P02 left "$D/keys.json" "$D/trace.json"
```

按键段为 `[帧数,按键,可选瞄准x,可选瞄准y]`。L/R/J 持续，D/E/F 在段首先后请求下穿、互动、射击。默认跑完单房输入，追加 `chain` 则过门下一帧换房，轨迹的 `room` 标房号，`t` 从零重计。加 `capture` 启用视图。换景前后用同一输入核对物理、受击及结算。

本入口独立于默认 V45 战役。过门延续血量、弹药、能量和壁攀资格，金币、齿轮与发现按房保留至本次运行结束。敌人与尝试级机关复入时重建。d223 只含森林侧接缝，可用 `progress=临时文件` 验证开闩回执。未接入正式玩家存档、奖励入账和完整世界转场。
