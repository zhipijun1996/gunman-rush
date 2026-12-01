# P04 折返旧路

从 P03 穿过 d003，手推车旁是一段宽田埂。可以利用这段距离对巡虫站射或后撤，也能借反冲越过它。从平路往上是三层水平田肩，普通跳可以逐级通过，采收台下的游兵守着第二个交战点。主路向西越过旧桥，沿田阶通向 P05 的 d004。

田柳采收台把可选的 TG01 放在树杈间。从东侧低踏板朝右下开枪，向西反冲到横梁。站稳后回身普通跳到东侧顶台，在齿轮旁主动领取。起跳过早或错过接板会落回下方田路，可以原路再试。[正式房源](../../../production/rooms/world/P04.json)

从桥面缺口下到第一处石肩，能看到近处桥铃和桥下草岸。向下走到草丛内，身边的草叶和表土逐渐淡开，露出木道和错层的石踏面。沿井肩下到 P17，再起跳回到原井沿，草口会随着上行重新揭开。回到外侧石肩，草岸恢复，地图记得已经探过这条路。P17 内的 G02 独立领取。

## 原速复录

在仓库根目录运行以下命令。先录制整房原图和两条回放，再从固定机位记录远看、进入、返程和草岸重新闭合四个画面，最后生成便于手机核对的四格图。

```sh
mkdir -p /tmp/plains-old-road
bash art/rooms/plains_intro/record.sh P04 /tmp/plains-old-road
bash tools/godot.sh --path production --audio-driver Dummy --fixed-fps 60 --script res://tests/p04_grass_camera.gd -- /tmp/plains-old-road
python3 art/rooms/P04/compare.py /tmp/plains-old-road
```

`P04.png` 是 3450 × 1325 原生全房图。`P04.mp4` 从东路进场、清敌、上田肩到折返取得 TG01。`P04-niche.mp4` 从桥墩下行，沿草口去 P17 并实际跳回。可以用 `P04.grass-closed.png` 和 `P04.grass-open.png` 在相同位置核对井口的遮挡。[连续路线验证](../../../production/tests/plains_old_road.gd) · [TG01 跨进程领取验证](../../../production/tests/plains_tg01.gd) · [美术来源](sources.json)
