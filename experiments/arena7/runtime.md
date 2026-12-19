# P07 实机取证

## 准备

在仓库根运行。使用已装好锁定 Godot 的 Linux 工作区。副本已有时直接使用，首次准备才复制。仅在副本缺失导入缓存时执行导入。stage.sh 只在隔离副本组装 res://arena7。房间脚本来自 experiments/arena7，实机输入和采集入口来自 tests/arena7。勿在链接建立后在该副本启动编辑器。封存后仅分离这四份测试源码与启动脚本的装配路径，八份 GDScript 和房源与录像所用字节一致，复跑主线、独立解法及胜负用例通过。

```bash
mkdir -p build/arena7
p="$PWD/build/arena7/project"
if [[ ! -e "$p" ]]; then cp -a production "$p"; fi
if [[ ! -f "$p/.godot/global_script_class_cache.cfg" ]]; then
  GUNMAN_DATA_HOME="$PWD/build/arena7/import" bash tools/godot.sh --path "$p" --headless --import
fi
# 仅当没有可用 X 显示器时，另开终端执行
Xvfb :177 -screen 0 4000x2100x24 -nolisten tcp
```

运行时优先用 DISPLAY，未设置时用 :177。脚本把 experiments/arena7/room.json 写入副本的 rooms/world/P07.json。缺少实验房源时取原版，A7_STOCK=1 也取原版。并行运行须使用同一份房源、不同输出名，图形取证建议串行以免窗口争抢焦点。P07 挂载可选的 slate.gd，A7_SLATE=0 关闭。存档隔离，音频用 Dummy。正式 WorldShell 新档在 P01 按原测试取得初始装备，宿主装入 P06 的 d006，再以触控过门至 P07。t=0 是落地后首个输入步结束，之前不取帧。

## 命令

```bash
run=experiments/arena7/run.sh
bash "$run" sim
A7_KEYS=0,20,59 bash "$run" keys
bash "$run" atlas
bash "$run" film
A7_DEVICE=keyboard bash "$run" play
```

各命令可追加输出名 NAME，默认为 probe。序列读取 experiments/arena7/NAME.json，或用 A7_ROUTE=/绝对路径/走法.json 覆盖。probe 没有序列时静立 60 步。play 不回放，入场后交给实际操作者。设备 A7_DEVICE 取 touch（默认）、pad、keyboard。设备输入均经过正式适配器，手柄和键鼠使用模拟的 Godot 事件，未测外接硬件。

```json
[{"n":30,"x":1},{"n":18,"jump":true,"x":1},{"n":30,"x":1,"jump":true,"fire":[0.5,1]},{"n":40,"x":1},{"n":60,"x":1,"jump":true},{"n":60,"x":1},{"n":150,"fire":"nearest","every":22},{"n":5,"use":true}]
```

每段 n 为正整数，省略为 1。x 取 -1 至 1，jump 表示持续按住，跨段保持需重复给出，省略即松开。use 仅段首上推。fire 为屏幕向量（右下为正）、活敌 ID 或 nearest。段首及每隔 every 步重新取方向并提交一次，无目标则不提交。向量瞄准使用触控拖放、右摇杆加右肩键或鼠标左键。键鼠会按正式准星修正。目标选择是测试辅助。

另可写 experiments/arena7/route.gd 后运行 `bash experiments/arena7/run.sh sim route`。每段前回调，返回单段字典或空字典结束。只读 session，勿在脚本内改变游戏状态。动态序列保存在 steps.ndjson。

```gdscript
extends RefCounted
func next(t: int, session: OrdinaryRoomSession) -> Dictionary:
	if t >= 60: return {}
	return {"n":1,"x":1 if session.player.position.x < 150 else 0}
```

分段试玩需在第一终端保持 live 进程，第二终端调用 step。首张图前静立一步。每六步和分段末保存 JPG。等待下一段时物理和动画均不推进。

```bash
bash experiments/arena7/run.sh live trial
# 第二终端
bash experiments/arena7/run.sh step trial
bash experiments/arena7/run.sh step trial '[{"x":1,"n":60}]'
bash experiments/arena7/run.sh step trial '[]'
```

## 输出

build/arena7/NAME-MODE 内有 room.json、source.sha、run.log、steps.ndjson、trace.ndjson，完成后生成 finished，内含总步数。同名重跑会覆盖。sim 无绘制，keys 按 A7_KEYS 的步号取 PNG，film 每两步取 clip/%04d.jpg，1280×720。原速合片可用 `ffmpeg -framerate 30 -pattern_type glob -i 'clip/*.jpg' -pix_fmt yuv420p replay.mp4`，仅画面。atlas 在序列末暂停并隐藏 CanvasLayer，用独立机位取 3680×1640 全景。原跟随镜头的轨迹保留到暂停前。

trace.ndjson 每个物理步一行，固定 60 Hz。位置 x/y 为角色中心，vx/vy 为速度，ground/wall 为接触，cx/cy 和 zoom 来自跟随镜头。input 是请求，axis、device 为实际路由，shots 为生效事件 [序号,方向x,方向y]，damage 为 [来源,目标,损血]。enemies 含位置和存活状态，wave 是已生成波数，active 是战斗状态，gates 含启闭和碰撞层，warning/drop_warning 是剩余时长。released 代表战闸解除，prompt 代表提示可见，clear、gold、revision 用于区分正式胜利确认与奖励。room、crossing 记录转场。若跨门或死亡，后续仍由正式宿主处理。

## 战斗日志（仅工程复核，不随盲审画面分发）

每只 enemies 的 behavior、state、state_time 取正式行为和阶段秒数。巡逻怪的 idle 可有接触伤害，统计先排除 dead。visible 按实际跟随镜头内的身体碰撞框相交判断，same_screen 另要求 player_visible。这里不测场景遮挡或玩家是否注意到。warning_points 是本波预告点，carriers 按实例记有碰撞的载台中心及实际乘坐 rider。projectiles 记仍在飞行的双方投射物 owner、id 和坐标，投射物与预告点按中心入画统计。同一步内已消失的投射物需对照 shots、damage。

旧房触控回放 `build/arena7/deck-keys` 共 648 步。t362 出现第二波三点预告，t427 到场，t463 高台敌人和跳跃敌人同时预警。跳跃敌人 t491 直接回收。角色 t496 踏上载台，高台敌人 t502 出招并生成三枚同屏投射物，t509 回收，t605 命中扣 1。另一路 `phases-sim` 未上载台，跳跃敌人 t491 实际出招、t533 回收。复测可将各输出目录下的 sequence.json 传给 A7_ROUTE 并设 A7_STOCK=1。

当实验 room.json 与副本 P07.json 哈希一致且 A7_STOCK 未设为 1，入场和重入会依次挂载已有的 Carrier7、Flock7、Framing7。A7_SLATE=0 仅跳过其后的 Slate7。run.log 列出实际挂载项。边界探针继承相同逻辑，需预先同步房源。trace 内的 carrier、flock 分别取载台和变体脚本自报的 telemetry()，与正式 enemies 状态分开记录。
