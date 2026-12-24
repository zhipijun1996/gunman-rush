# 灰盒门口回归

Godot 4.7。仅用于 P02、P03 隔离实验，未接正式房间、过房动画或存档。将本目录 ports.gd 分别复制到隔离工程 m2/ 和 m3/，对应的 m2_shell.gd、m3_shell.gd 分别复制为 shell.gd。旧宿主在建地形前调用 shell.setup，使用同一份 solids、ledges、VAULT 绘制与建碰撞。移除旧 seam 细线。物理帧按 Shell.Ports.crossing(previous,p,Shell.SIDES,Shell.WELLS) 检测中心向外越线。登记跨度与可通过断面分开。门台由各案在正式地面向内铺至少96像素实地，回程井岸可沿用单向台。

运行 `python3 tools/room_lab/ports95/check.py` 独立核查越线、厚墙和井口。追加 `--host /隔离工程绝对路径` 核对脚本一致性并用两个 boot.gd 的 60 Hz server 自动跑合成小场景，含五口平走、跳出、单向台下穿、门下跳顶，两井出生与下落、导入与重新开局。仅验证公共宿主与边界。每个实际布局的可达性、奖励、开口映射和对侧衔接仍需另测。
