# 巡航机与调律台

在仓库根目录运行。桌面试玩使用原生手柄或屏幕触控。直进 P21 只补齐两个来路条件。直进 P18 还补已胜标志，不送金币和技能。正式存档需沿小镇与塔底路线进入。统一试玩以外的战役保持原技能。

```sh
godot --path production --script res://game/room_play/run.gd -- P21 d400
godot --path production --script res://game/room_play/run.gd -- P18 d401
```

## 第二轮复现

```sh
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P21 d400 "$PWD/tools/room_play/tide/journey.keys" /tmp/journey.json world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P18 d401 "$PWD/tools/room_play/tide/practice.keys" /tmp/practice.json world
```

每行输入为持续物理步数、按键串和可选瞄准向量。L、R 移动，J 跳，D 下穿，F 射击，S 技能，E 互动。按键串是回放协议。大波沿技能方向出膛，触控轻点默认朝向，拖动可改方向。普通子弹没有这道波面。

| 输入 | 起点 | 核对 |
| --- | --- | --- |
| journey.keys | P21 d400 | 两块检修台、40 次有效命中、确认胜利、主动领招、普攻被挡、脉冲穿透击铃、升台 |
| duel.keys | P21 d400 | 同一条实战直到进入 P18 落稳 |
| practice.keys | P18 d401 | 只看调律台和蚱蜢，不赠技能 |
| passage.keys | P21 d400 | 战前从井口退回小镇再进入 |
| return.keys | P18 d401 | 未领招退回战场再折返，不重开战斗 |

脚本采用 60 Hz。F 和 S 是普通枪与技能输入，房间切换不会重新灌入测试进度。P18 领取后即允许走固定板路线，已接入 [P09 回镇与工城岔口](../harbor/README.md)，旧版送审录像止于本侧。录制包含领招时，采集节点要在暂停期间继续工作。

## 首版旧输入

`boss.keys`、`first.keys`、`second.keys`、`crest.keys` 对应首版源码 `3c0250939`。前版巡航机生命为 40，试招时没有蚱蜢。请在对应版本重放旧输入。

## 正式视图的近地特效

从 P18 左口领招。`seed-sweep.keys` 直接前移挥波，`seed-aim.keys` 先换角度点射，贴近麦丛再挥波。两次都稍偏上，覆盖穗秆受压、回弹与细小火花收束。用正式渲染逐帧核对这两段，检查绘制日志，纯逻辑回放无法验证。

```sh
export SUNRISE_ROOT="$(mktemp -d)"
python3 -B tools/room_play/sunrise/film.py seed-sweep P18 d401 tide/seed-sweep.keys --stills --samples "$(seq -s, 303 369)" --release
python3 -B tools/room_play/sunrise/film.py seed-aim P18 d401 tide/seed-aim.keys --stills --samples "$(seq -s, 475 606)" --release
```

显示号和软件渲染配置见[实录工具](../sunrise/README.md)。
