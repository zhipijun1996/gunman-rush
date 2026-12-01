# 粮场、磨坊与根桥 · v43

从 P05 的检修板跃进磨坊南侧，在实土驳岸观察停靠的运粮吊盘。直接登盘会停在原位。从停盘向卸货口满跳加反冲仍会落回装货地面。回踩左侧离合踏板，踏离后利用保留的机械行程登盘，随折线提升到转运口，跳离站上 65 像素宽的卸货口再落至双秤。先压 A 使 B 升高，再用反冲转到 B，可任选粮仓钱箱或东边镇路。未经称重，初始枪加完整跳跃分别短缺约 126 和 67 世界像素。货箱与磨坊工资箱独立出 35 和 12 枚。东面只保留磨坊排水沟，短跳登上草岸便可沿田栏平走至 P07。

镇路可回到磨坊房体；W 使高墙、工资台和 P10 上口可达。西沟的两个挂点分别套在同一棵田橡的分枝上；从磨坊屋顶向西远投反冲也会落在可走回的干渠底，拥有 H 后可以两次换根，抵达 F16。磨坊、粮秤木构、近岸树和村屋沿用本目录记录的独立画件。吊盘与离合由机关库 `platform.moving`、`switch.pressure` 组合；攻略所见的双秤则始终是另一套载重实体。

全景为 2950 × 1700 世界像素，按一比一输出。

## 画件与来源

几何与绘制锚点见 [P06.json](../../../production/rooms/world/P06.json)。土岸、落脚的草冠和沟底使用风铃平原的 32 像素、47 邻接纹理。下列景片均使用房间底中心锚点。送料机的木立柱从装货层起立，斜撑随轨道倾角承托两处导向座。真实人物、宝箱、两个环、荆棘、盘面和吊绳由各自的运行组件绘制。

| 位置 | 取材与处理 |
| --- | --- |
| 南边门 | 天空复用 `scenery/plains_trail/lowlands.webp`，接板、受力木托和留在下层的木桩取自 `scenery/p05/`。P05 和 P06 跨线共享木板的落脚面。 |
| 西岸橡树 | `oak-source.png` 是本房定稿的 OpenAI ImageGen 透明母图。按 600 × 322 像素采样，树脚落在西草岸，枝冠向沟上生长。世界点 (545, 634) 与 (715, 634) 的挂环由机关绘制。枝冠后为开敞天空，失手可落沟。 |
| 磨坊 | `mill-source.png` 是本房定稿的 OpenAI ImageGen 透明剖面母图。将左右柱和三段脚座对准真实台面，底层敞开。角色可在两柱间攀升，在高度 163 的检修架开启工钱箱，登上高度 100 的水平冠梁进入 P10。与身体接触的梁面取自本区 `assets/plains_v07/native/mill_walkway.png`。 |
| 风轮 | 独立四叶取自本区 `scenery/plains_trail/junction_rotor.png`，尺寸 174 × 174。轴心在 (1191, 263)，每圈 36 秒。建筑剖面、外缘木板和叶片分别位于绘制层 −6、−5、−2，角色和工钱箱位于叶片前。 |
| 粮场和镇路 | 桥脚、吊架及木盘的纹理源在 `build_grain_gantry.py`，绳索两端由正式运行时连接到同一对运动盘。货箱、草场护栏取本区 `storage_crates.png` 和 `orchard_fence.png`。远处小镇从一所驿房和侧面的开棚取景，分别使用 `station_houses.png` 及 `waiting_shelter.png`，通过麦田的淡雾和实地面衔接。 |

## 重建与实录

重新烘焙画件可运行 `python3 art/rooms/P06/build.py` 和 `python3 art/rooms/P06/build_grain_gantry.py`。首次录制前运行 `bash tools/godot.sh --headless --path production --editor --import`。

普通房输入回归在 `production/tests/plains_p06.gd`。从工程根执行 `bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p06.gd`。在可绘图的桌面用 `bash art/rooms/plains_intro/record.sh P06 /tmp/windward` 导出原尺寸整房和原速触控视频。实录从 P05 纵向跨门开始，走完离合、转运、双秤，最后站上镇路。

[触屏实录脚本](play.gd) · [复录入口](../plains_intro/v29/record_windward.sh)
