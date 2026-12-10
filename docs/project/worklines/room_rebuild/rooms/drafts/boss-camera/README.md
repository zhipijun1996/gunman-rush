# 首领房单屏实机复核

v45 的 24 份正式首领遭遇中，P21 和 P22 已绑定原生作战场景。其余 22 份保留世界合同，尚无对应正式作战房。P07 属于普通波次。正式房从进入、交战直至领奖均保持整间一屏。[逐项合同与实装状态](registry.json)

| 正式房 | 可玩边界，世界单位 | 触控实走 | 补充画面 |
| --- | --- | --- | --- |
| P21 镇下旧风车院 | 左 600，右 1400，上 125，下 575 | P08 井口 d400 入院，确认 45 币后从 d401 走进 P18。战败回西驿充电站，再从原井挑战 | [整房](P21-full.webp) · [普通机位](P21-1280x720.webp) · [原生战斗片段](P21.mp4) |
| P22 牧风者风庭 | 左 0，右 800，上 1250，下 1700 | 从 P10 经 d595 进入、充电、主动挑战，完成三阶段，单独领取 B28，再回 P10。战斗时右台充电服务关闭 | [整房普通机位](P22-1280x720.webp) · [原生战斗片段](P22.mp4) |

两房均有 800×450 的实体空间，倍率 1.6。四边各从可活动一侧发射穿过边界的短射线，将实际命中的物理面与原生视口逆变换比较。下表列出归档窗口中的游戏画布，外围由 Godot 按比例留边。六次测量中，碰撞射线误差全为 0，视口边缘的最大浮点差为 0.000062 世界单位。

| 真实窗口 | 有效画布（窗口像素） | 逐边原始读数 |
| --- | --- | --- |
| 1280×720 | (0,0)，1280×720 | [P21](P21-1280x720.json) · [P22](P22-1280x720.json) |
| 1560×720 | (140,0)，1280×720 | [P21](P21-1560x720.json) · [P22](P22-1560x720.json) |
| 960×720 | (0,90)，960×540 | [P21](P21-960x720.json) · [P22](P22-960x720.json) |

两个四秒短片使用正常摄像机、角色输入和原生首领动作。拍摄专用入口把具备条件的玩家放到现场丢闸前的位置。连续路线另由实机触控执行，包含原门进入、充电、明确击破、领奖与退出。P21 另走过原井折返，P22 另验重进与读档。当前画幅证据来自桌面 Godot 窗口。手机审核页的图和视频只供审看。[P21 连走](P21-route.log) · [P21 攻防与地波](P21-duel.log) · [P21 真实死亡](P21-retry.log) · [P22 三阶段](P22-route.log) · [P22 充电权限与真实死亡](P22-retry.log)

## 复现

以下命令从仓库根目录运行。有显示服务时产生正常机位的图与测量 JSON；加 `--headless` 可在无显示环境复核四边碰撞。调整 `--resolution` 可复核上表画幅。替换 P21 为 P22 可拍摄牧风者。附加帧目录参数可输出 30 fps 的原始画面序列。

```sh
mkdir -p /tmp/boss-screen
bash tools/godot.sh --path production --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 \
  --script "$PWD/tools/room_review/capture_boss_screen.gd" -- \
  res://rooms/world/P21.json /tmp/boss-screen/P21 /tmp/boss-screen/P21-frames
bash tools/godot.sh --headless --fixed-fps 60 --path production --script res://tests/plains_p21_route.gd
bash tools/godot.sh --headless --fixed-fps 60 --path production --script res://tests/plains_p21_recovery.gd
bash tools/godot.sh --headless --fixed-fps 60 --path production --script res://tests/plains_windkeeper.gd
bash tools/godot.sh --headless --fixed-fps 60 --path production --script res://tests/plains_windkeeper_retry.gd
```

较早的隔离场景图只用于看重做前闸门、地板厚度和相机之间的几何关系，当时的拍摄入口未装载远景。[旧 P21](old-P21.webp) · [旧 P22](old-P22.webp)
