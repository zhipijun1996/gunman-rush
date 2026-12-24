# P06 运粮场 · 隔离灰盒回放

`p06.json` 是匿名选稿的原始整房草图。选定后才在真实游戏的普通房间会话中搭建这一份。它不注册为绑定或内容候选，也不写存档。

依赖 Linux、Bash、Python 3 和仓库锁定的 Godot 4.7.2 定制发行版。按根目录 README 准备引擎并完成 production 资源导入。录屏另需可用的 X11 DISPLAY 或 PATH 中的 Xvfb、Mesa/OpenGL、带 libx264 的 ffmpeg。

```bash
# 从仓库根目录执行。第二个参数默认 revised。
bash tools/studio_trial/run.sh run baseline
bash tools/studio_trial/run.sh suite baseline
bash tools/studio_trial/run.sh run
bash tools/studio_trial/run.sh suite
bash tools/studio_trial/run.sh film
```

输出在 `build/studio/runtime/`，首版放在其 `baseline/`。run 和 film 都重写 trace.csv，suite 写 tests/ 下的专项轨迹和 tests.log，film 另写 frames/ 与无声 attempt.mp4。trial.json 仅是静态房源，动态吊斗由 trial.gd 在开局时加装。重复录制会刷新该版本的 JPG 序列。

- 读取 V45 P06 四口与边界，保留主相机区域，去掉旧房间场景、机关、局部相机区和内容点。静态承重面用正式 solid / timber，吊斗是单向 AnimatableBody2D 原型。用 OrdinaryRoomSession、WorldCamera 和原玩家控制器，关闭触控与控制器自动 tick，按固定 60 Hz 经输入路由驱动每帧 physics_tick。录屏每两个物理帧抓一次完整视口。无坐标修正、剪接或途中重置。
- 主路线从 d005 出生，角色中心实际越过 d006 右边界且高度在洞口内才可计作贯通。没有加载 P05 或 P07。没有测试 W/H 解锁、战斗、跨房存档、触摸手感、设备帧率及真人判断。吊斗和绘制层是本次试验原型。
- 轨迹记录每帧输入、动作序号、位置、脚底、着地、累积实发次数、速度和相机中心。镜头读数取自当前角色 tick 后、当帧相机更新前。专项数字为目标起跳 x，允许实际行走离散误差。每项只用一种固定输入时序，离散样本不能外推为连续安全区。

## 怎样读回归结果

`expected=true` 表示该版本重现了预期现象。首版的两个问题也作为对照保留，不能据此认定首版通过验收。返工版在同一份草图上把 y1050 固定踏面右端从 x1350 延到 x1425，吊斗同步收窄 75，右端仍在 x1580。上站右岸驻足会唤回吊斗。粮粒下移到斗沿下面，亮边与固定踏面统一。再次独审时，两位观察者均把背景斜梁看成可走路径。最终回放取消这条轮廓，保留右岸上空的稀疏落粒，未再更改碰撞。

| 项目 | 首版 | 最终版 |
| --- | --- | --- |
| 主线 d005 至 d006 | 1 次反冲，791 帧 | 1 次反冲，791 帧 |
| rescue | 失足落到 y1150，两跳经 y1090 脱槽并过右界 | 相同 |
| reverse | d006 逆行至右岸等待 425 帧仍无吊斗 | 召回，登斗并乘至 y1530 |
| shaft / shaft_right | d014 居中落在 y1050，向右走到 x1402 漏到 y1530 | 两次都落在 y1050 |
| 1840、1860 | 过早起跳，跌到 y1090 的救援踏板 | 相同 |
| 1880 至 1980 每隔 20 | 6 个起跳点都落到对岸 y1030 | 相同 |
| jump_only | 未测 | x1932 同点只跳不反冲，首次着地 (2136.60, 1089.93) 在救援板 |
| shaft_held | 未测 | d014 出生持续向右至首次着地，落在 (1567.92, 1530) 下站 |

失手路线全程也能零反冲通关，风槽实际奖励快速通过。逆行抵达下站后若一直站在斗内会再启动。无 W 从 P10 井落下只检查了三种输入，持续向右仍会绕过 y1050 固定踏面。当前目标止于验证灰盒评审与返工，不构成正式房间验收。
