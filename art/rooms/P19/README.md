# P19 田渠侧沟

从 P02 东井落下，可以在第一块接板上直接跳回井口。继续往东，经绞盘和两级检修台走到渠岸，清开田埂小虫，再从最右的旧石阶下到高架背后的干渠。右下平岸留出落稳和瞄准的空间，失步游兵在同一水平线上巡行。两只敌人分别使用区域表的三币和五币掉落。[正式房间](../../../production/rooms/world/P19.json)

沿右下渠床向西走，到中央的湿木板和起跳岸才第一次看清整个堰面。起跳岸脚面高程为 610，堰顶为 393；左跳后向右下方开枪，反冲能把角色送上压顶石。普通跳越不过竖直迎水面，会滑落到高程 664 的淤泥底。可以跳上搁在两个承口间的检修板，再向右回岸；板踩久了会塌，也可以从软泥中原地起跳，绕过右承口，直接回到起跳岸。区域内的可站立面全部水平；折角、回程台阶和井唇均有真实碰撞。

堰背向西留出稍低的砌石凹口。从这里控制落点，到左侧荆棘旁的安全泥台，向右落入 P20。继续往西闯入荆棘会损失一格生命，并回到刚离开的凹口。P20 回来时先落在井口右唇，此方向踩刺会重试于右唇。由西侧泥台和凹口普通跳回堰顶，往东落回中央岸，沿原来的右下干渠逐级跳回上岸。全程只用 P01 初始枪与普通跳。

## 构图与素材

| 部位 | 原生拼装 |
| --- | --- |
| 上渠、堰与下井 | 岸体和检修阶由风铃平原 32 像素、47 邻接地形按碰撞绘制。中央堰的迎水面与压顶石使用磨坊砌面。出水口与 P20 共享 `mill_masonry` 套砌，净宽均为 96 单位。 |
| 右下高架 | 后方的宽底扶壁取自 `assets/visual_director/waterworks_v1/well_abutment_left_v1.png`，柱头伸入上渠，柱脚落在下层干岸。巡敌在扶壁前的可走空间活动。 |
| 渠壁、沉积层 | 远层取自平原原图 `well_curved_wall-generated.png`。水工渠壁 `waterworks_recess_v1.png` 接入两岸，底边沿碎石线渐隐。左下的冲刷痕接上 P20 同一张 `strata_master.webp`。 |
| 附着件 | 绞盘、短木榫与稀苔使用平原 `well_winch_mount`、`mill_corbel`、`mill_post_segment`、`bank_moss`。中央木板的开裂和复位由正式机关绘制。下层荆棘逐段附着于泥台的 54 × 24 伤害面。 |

## 复验

原速演示从正式标题拾枪，在 P02 西岸接续。沿东井进入 P19 后，`lower_enemy`、`decision`、`sump`、`spillway` 分别记录下层射界、中央起跳岸、失手后的恢复点与堰顶。P20 的演示复用同一段进房动作。荆棘短片单独演示受伤、近处重试和正确下井。[拍摄输入](play.gd) · [荆棘短片](briar.gd) · [两门与地形专项](../../../production/tests/plains_p19.gd)

上一版实存档来自 P19 通向 P20 再返回井唇的实际角色，含已倒巡虫及三枚未捡的散币。兼容测试覆盖角色身在 P19，以及从 P20 重访旧 P19 的两种情况，核对金币、敌人、门侧与再次写入。[旧档样本](../../../production/tests/fixtures/v37_p19_outlet.json) · [普通存档兼容专项](../../../production/tests/world_save_compatibility.gd)

```sh
python3 art/rooms/P19/bake_scenery.py
bash tools/godot.sh --headless --path production --import
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p19.gd
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/world_save_compatibility.gd
bash art/rooms/plains_intro/record.sh P19 /tmp/plains-room-review
```
