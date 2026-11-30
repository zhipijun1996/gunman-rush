# P06 风车岔路

P05 的短检修板通到本房南边。由下层向东走进粮场，压下右侧秤盘，左盘随之抬升。借盘面反冲可以登上粮桥走向 P07，也可换到桥西的货龛，拾取 35 枚旧币。西沟从田埂逐级接回磨坊。取得钩索后，林冠下两枚实际钩点通向西面 F16；取得墙跳后，磨坊两根挡板间的窄井可以通到工钱小台和 P10。小台宝箱有 12 枚旧币，顶口在可站立的磨坊冠梁上方。

## 房间装配和美术来源

几何与绘制锚点见 [P06.json](../../../production/rooms/world/P06.json)。土岸、落脚的草冠和沟底使用风铃平原的 32 像素、47 邻接纹理。下列景片均使用房间底中心锚点。真实人物、宝箱、两个环、荆棘、盘面和吊绳由各自的运行组件绘制。

| 位置 | 取材与处理 |
| --- | --- |
| 南边门 | 天空复用 `scenery/plains_trail/lowlands.webp`，接板、受力木托和留在下层的木桩取自 `scenery/p05/`。P05 和 P06 跨线共享木板的落脚面。 |
| 西侧林冠 | `art/rooms/P04/earth_section_master.webp` 的物理土层、区域 `world_elements/forest_stage/thorn_forest_v2.png` 的低饱和树荫，裁在实际根冠多边形内。弯根从 `scenery/forest/old_trunk.png` 取纹，两个主根各有不同分叉，分别接到世界点 (295, 356) 和 (465, 356) 的可挂环。西岸内侧借用 P05 的林缘树影，外缘收回实土。 |
| 磨坊 | 踩面、柱面用 `assets/plains_v07/native/mill_post_segment.png`、`mill_beam_segment.png` 单独铺设。短水平接缝对应可站的颈檐。通行层复用本区 `mill_timber_bent.png`，两端分别落在肩台的两级实面。透过底层可以看见机架后的田坡；上层工钱台留净空。轴架取 `mill_drive_frame.png`，轮叶取 `junction_rotor.png` 的原生轮毂与四叶。叶轮以每圈 36 秒旋转。 |
| 粮场和镇路 | 桥脚、吊架及木盘的纹理源在 `build_grain_gantry.py`，绳索两端由正式运行时连接到同一对运动盘。货箱、草场护栏取本区 `storage_crates.png` 和 `orchard_fence.png`。远处小镇从一所驿房和侧面的开棚取景，分别使用 `station_houses.png` 及 `waiting_shelter.png`，通过麦田的淡雾和实地面衔接。 |

## 重建与复核

在仓库根目录重新生成单件纹理。入口使用项目 Godot 版本，运行媒体脚本需要可绘制的 X11 显示。

```sh
python art/rooms/P06/build.py
python art/rooms/P06/build_grain_gantry.py
bash tools/godot.sh --headless --path production --editor --import
mkdir -p /dev/shm/p06-production-media/tmp
TMPDIR=/dev/shm/p06-production-media/tmp bash art/rooms/plains_intro/v29/record.sh P06 /dev/shm/p06-production-media/final
```

录制会生成一张 1770 × 1020 的实房整图、正常横屏机位，以及通镇、货龛、塔内工钱和林冠四条原速路线。观察西侧时可看两环与根网的接点及失手落沟的脚面。观察东边时可核对索的两个端点随着受重和回位移动方向相反。踏上风车上梁后，北出口与接收房的木面应当可读。
