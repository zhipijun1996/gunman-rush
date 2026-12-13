# P08 钟外小镇 · 三孔桥

[手机整图与邻房对照](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p08/) · [候选房源](../../../../docs/project/worklines/room_rebuild/rooms/drafts/P08-candidate.json) · [设计记录](../../../../docs/project/worklines/room_rebuild/rooms/P08.json) · [实机证据](../../../../docs/project/worklines/room_rebuild/rooms/drafts/P08-evidence)

v45 独立试玩候选，保留正式房和历史确认记录。进入镇区沿用 P07、P09 所见的平原远景。旧画的屋缝残留天色，街下花坡又形成第二道地平线。这里改用三栋独立建筑。西驿风向标、铃铺红篷、作坊的圆窗和铁砧都能在普通镜头内读到。街面以下，三孔桥让同一片远景透出来。桥墩与拱券均为背景，草边和黄边木板给出脚下边界。全房 2850 × 1750，固定实体占 31.24%，可站立的外露顶面全部水平。

## 两条行程

- 从 P07 来镇，站钟与充电室在西，米拉和铃铺在中部。东闩从 P09 侧打开。街心升降廊通 P12 观景台，继续向右入塔调查。
- 铃铺前两段挂红旗的薄木板可下穿。东板近长桌，西板近落井处。沿长桌层的左侧草边落到转轮，或穿过两块踏板直下南井。资格不足会回右岸。回程可射右侧小钟调节转轮，借轮台跳回长桌，再从西板下方向下射击回街。保留安全镇的休息节奏。

## 资产与复建

本目录两张原图由 OpenAI ImageGen 为项目生成，参考均来自本仓库。下列为出图要点，原图随库保留以复建游戏资产。

- `source.png` 参考 `production/assets/scenery/p08/` 下的 west_station、mira_arcade、east_workshop 以及 p07/capstan_house。透明正立面图集，低饱和青灰瓦、橡木、铜件和琥珀灯。红篷铃铺开柜台，下层留长桌，入户门在宽度约 63% 处。西驿立风向标，铁铺敞开露铁砧。房屋不自带地面。
- `arches.png` 参考新图集和 p14/freight_arch。正投影石木桥背层，三道通透圆拱，中孔略宽。砖褐、灰石与苔色。轮、草沿和天空分层配置。
- `bake.gd` 将三处楼体裁出，与桥身一起按两世界单位一像素采样，最近邻还原尺寸。输出到 [p08_mill](../../../../production/assets/scenery/p08_mill)，底部中心依次为西驿 (481,875)、铃铺 (1706,1064)、作坊 (2448,875)、桥身 (1100,1696)。下穿旗为手写 SVG。风磨取自 P06，吊架与顶站分取原 P08 素材。四个可乘踏板、停复铃和升降台由既有机关驱动。

在仓库根目录运行。原图变化后才需要前两步。普通试玩使用独立临时档，在最后加 `--bound` 可对照已绑定房。

```bash
bash tools/godot.sh --headless --path production --script "$PWD/art/rooms/P08/mill/bake.gd"
bash tools/godot.sh --headless --path production --import
bash tools/godot.sh --path production --script "$PWD/tools/room_review/play_candidate.gd" -- P08 d007
```

## 复核

```bash
e="$PWD/docs/project/worklines/room_rebuild/rooms/drafts/P08-evidence"
out=$(mktemp -d)
bash "$e/run.sh" "$out/p08"
bash tools/godot.sh --headless --fixed-fps 60 --path production --script "$e/doors.gd"
bash tools/godot.sh --headless --fixed-fps 60 --path production --script "$e/approaches.gd"
python3 tools/room_review/room_production.py check P08 --stage design
```

有图形环境和 ffmpeg 时，可用 `bash "$e/run.sh" "$out/movie" --capture` 录五段实机。用 `bash tools/godot.sh --path production --script "$e/whole.gd" -- P08 "$out/whole.png"` 复拍整图。分段录像与连续过房采样分别见五个 MP4 和 return.json。

镇内与剧情锁 42 项、两间室内 26 项。补测 approaches.log 有 51 项，前半从 P06 进入 P07 清场，过西门往返。后半直接从 P09 门内起步开闩，经过铁铺原路返回。四个门可在试玩命令中换入 d007、d008、d016 或 d400 并加 `--smoke` 检查出生点。

独立盲读与熟练路线审片通过。首次手动试玩、历史存档迁移尚待验证。井口共用提示仍写「北边外阶」，当前上行靠街心吊台。第三面旗指向落井轴线，长桌层可走草边在旗右 170 单位终止，需复核横木是否会被误读成落脚面。保留正式房版本，勿将旧存档载入候选。

## 素材指纹

```
6827a824d44f6282773420f2c6d9b754875e713f1a1b6e96cd75e79614918b98  art/rooms/P08/mill/arches.png
a6af9925af3f1a10edb9bbd9857b3d82aada03cf9c96928dc1f6c99e25102be1  art/rooms/P08/mill/source.png
6ab5fa76002c30448f94afab3366f16dfce055414aa989e2f9c729a8e9a993ce  production/assets/scenery/p08_mill/arcade.webp
0c07f9884b247b0d81ce0656c01e0d6d83d7c212e4e56fac06b23acc1d3ffcbe  production/assets/scenery/p08_mill/bellhall.webp
966b865cbb97a8e3b9adc1d19cddaeadcfee8007ad1f8ca7f5053523e263bbb8  production/assets/scenery/p08_mill/smith.webp
350053f6f5183369bbc1c0a840c5e0830ef00014e0ce8b51a92c1526bb22e1e0  production/assets/scenery/p08_mill/station.webp
1d462081875527f7743cd782e044affbdbe2b80194382291117798c55a38cae9  production/assets/scenery/p08_mill/drop_pennant.svg
```
