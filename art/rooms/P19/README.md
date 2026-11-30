# P19 田渠侧沟

P02 东井下方的接水台留出立即跳回井口的空间。沿检修绞盘走向东岸，先从石肩下到干泥上的巡虫身旁。清开这段相对平坦的射界，再向西面对旧堰。堰顶比起跳岸高 61 个世界单位；跳起后向右下开枪，反冲能把角色送上西侧压顶石。失手会落进有实底的淤泥床。松木板受压后会塌落并复位，从板面、堰脚分两步可爬回起跳岸。[正式房间](../../../production/rooms/world/P19.json)

压顶石背后有一段失修的排水阶。站上内侧砌阶能看见下层草台西侧长满荆棘；下行时向左迈出阶沿，收住移动落在草台内侧，再向右进入排水口。继续冲向外岸会受伤，回到刚离开的内阶。P20 返程落在排水口右唇，先跳回草台内侧，向上起跳后再转向东边较高的砌阶。如果在这一段踩刺，会回到井口右唇。两个方向各有一个就近重试点。

井口左右两颊沿真实地形向下收拢，湿砖在洞底接上 P20 的套砌，洞后已经露出下层淤积砂土。回到堰顶后，往东反冲越过沟，沿绞盘原路返井。整个折返使用 P01 的初始枪。P19 的巡虫使用区域掉落表，齿轮位于 P20 的藏物处。

## 拼装与复录

| 部位 | 来源和拼装 |
| --- | --- |
| 土岸、检修踏面与堰顶 | 岸线由风铃平原 32 像素、47 邻接的正式 TileSet 随实体形状绘制。堰顶用局部旧砌面。出水口两侧实体用与 P20 相同的 `mill_masonry` TileSet 砌井，96 单位的净开口可双向通过。 |
| 弯曲的渠后壁 | `assets/plains_v07/source/well_curved_wall-generated.png` 提供远层暗砖。中层旧水工壁取自 `assets/visual_director/waterworks_v1/waterworks_recess_v1.png`；两侧伸入岸体，底部沿不规则沉积线渐暗。 |
| 井颈与荆棘 | 井颈后裸露的沉积层裁自 P20 同一张 `art/rooms/P20/strata_master.webp`，随冲刷线渐显。左岸荆棘为 `hazard.spikes`，根部逐段贴在下层草台的上表面，外观与伤害共用同一个 47 × 24 的包络。 |
| 绞盘与附着件 | 轮架、木榫与稀苔分别取自 `assets/plains_v07/native` 的 `well_winch_mount`、`mill_corbel` / `mill_post_segment`、`bank_moss`。木支撑从检修台背面落在干岸，松木板的裂落由实体状态绘制。 |

从仓库根目录运行。专项先在正式 P01 拾枪，再将角色放到 P02 东井接板。随后跨越两道真实门、验证普通跳失手、踩塌与复位、正反两次反冲、落点有偏差时两侧各自的荆棘扣血与近场恢复，以及无伤返程。录屏从正式标题开始，在 P02 西岸接续，越田埂、下东井后全程使用正式触控输入。定帧 `decision`、`sump`、`spillway` 分别显示东岸抉择、可恢复落点与越堰后的落脚；`tailrace` 和 `drain_mouth` 显示内阶看荆棘、下层安全台看井口。[材质处理](bake_scenery.py) · [触控复录](play.gd) · [专项验证](../../../production/tests/plains_p19.gd)

```sh
python3 art/rooms/P19/bake_scenery.py
bash tools/godot.sh --headless --path production --import
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p19.gd
bash art/rooms/plains_intro/record.sh P19 /tmp/plains-room-review
```
