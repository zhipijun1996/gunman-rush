# P19 田渠侧沟

从 P02 东井进入 1200 × 1150 的 P19。第一块接板位于 x=600 的井口正下方，落稳后可以原地跳回。继续深入时，沿上下交错的检修台从 78、166、254、342 的踩面依次下行，穿过旧进水口抵达绞盘。再沿渠岸清开田埂小虫，再从最右的旧石阶下到高架背后的干渠。右下平岸留出落稳和瞄准的空间，失步游兵在同一水平线上巡行。两只敌人分别使用区域表的三币和五币掉落。[正式房间](../../../production/rooms/world/P19.json)

沿右下渠床向西，走下两级便到了堰脚。这里从堰面到后方台阶是一整段 168 单位宽的水平草岸，脚面高程为 1070，堰顶为 853。左跳后向右下开枪，用反冲登上堰顶。普通跳会撞到迎水面，角色直接落回起跳岸。可以就地反冲重试，也可以向右退几步，重新瞄准。区域内的可站立面全部水平，折角、回程台阶和井唇均有真实碰撞。

堰背向西留出稍低的草沿。从这里控制落点，到左侧荆棘旁的安全泥台，向右落入 P20。继续往西闯入荆棘会损失一格生命，并回到刚离开的凹口。P20 回来时先落在井口右唇，此方向踩刺会重试于右唇。由西侧泥台和草沿普通跳回堰顶，往东落回中央岸，沿原来的右下干渠逐级跳回上岸。全程只用 P01 初始枪与普通跳。

## 构图与素材

| 部位 | 原生拼装 |
| --- | --- |
| 上渠、堰与下井 | 岸体和检修阶由风铃平原 32 像素、47 邻接地形按碰撞绘制。中央堰的顶草、迎水面、堰脚和连续起跳岸都使用同一套平原 TileSet。仅在 P20 排水口两侧各 32 单位宽的门颊使用 `mill_masonry` 套砌，两房的净开口均为 96 单位。 |
| 右下高架 | 后方的宽底扶壁取自 `assets/visual_director/waterworks_v1/well_abutment_left_v1.png`，柱头伸入上渠，柱脚落在下层干岸。巡敌在扶壁前的可走空间活动。 |
| 渠壁、沉积层 | 远层取自平原原图 `well_curved_wall-generated.png`。水工渠壁 `waterworks_recess_v1.png` 接入两岸，底边沿碎石线渐隐。左下的冲刷痕接上 P20 同一张 `strata_master.webp`。 |
| 附着件 | 绞盘、短木榫与稀苔使用平原 `well_winch_mount`、`mill_corbel`、`mill_post_segment`、`bank_moss`。下层荆棘逐段附着于泥台的 54 × 24 伤害面。 |

## 复验

原速演示从正式标题拾枪，在 P02 的 d330 井肩接续。沿东井进入 P19 后，`lower_enemy`、`decision`、`retry_bank`、`spillway` 分别记录下层射界、中央起跳岸、失手后落回原岸与堰顶。P20 的演示复用同一段进房动作。荆棘短片单独演示受伤、近处重试和正确下井。[拍摄输入](play.gd) · [荆棘短片](briar.gd) · [两门与地形专项](../../../production/tests/plains_p19.gd)

两份原生旧档都由实际角色从 P20 返回 P19 后生成。较早的单巡虫档留有三枚未捡金币；原木板版的角色已击倒两只巡敌，拾取游兵五币，巡虫三币仍在地上。兼容测试从 P19 原地读取，也从 P20 重访 P19，再次重启检查两只敌人的生死、门侧、钱包、收入收据和未领取的每枚金币。[单巡虫旧档](../../../production/tests/fixtures/v37_p19_outlet.json) · [双巡敌旧档](../../../production/tests/fixtures/v37_p19_both_patrols.json) · [存档验证](../../../production/tests/world_save_compatibility.gd)

```sh
python3 art/rooms/P19/bake_scenery.py
bash tools/godot.sh --headless --path production --import
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p19.gd
GUNMAN_DATA_HOME="$(mktemp -d)" bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/world_save_compatibility.gd
bash art/rooms/plains_intro/record.sh P19 /tmp/plains-room-review
```
