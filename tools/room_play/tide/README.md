# 巡航机与调律台

在仓库根目录运行。桌面试玩使用原生手柄或屏幕触控。直进 P21 只补齐两个来路条件。直进 P18 还补已胜标志，不送金币和技能。正式存档需沿小镇与塔底路线进入。统一试玩以外的战役保持原技能。

```sh
godot --path production --script res://game/room_play/run.gd -- P21 d400
godot --path production --script res://game/room_play/run.gd -- P18 d401
```

## 复现

```sh
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P21 d400 "$PWD/tools/room_play/tide/boss.keys" /tmp/boss.json world
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P18 d401 "$PWD/tools/room_play/tide/crest.keys" /tmp/crest.json world
```

每行输入为持续物理步数、按键串和可选瞄准向量。L、R 移动，J 跳，D 下穿，F 射击，S 技能，E 互动。按键串是回放协议。大波沿技能方向出膛，触控轻点默认朝向，拖动可改方向。普通子弹没有这道波面。`boss.keys` 到战后过门。`crest.keys` 从左口入场领招，跳射观察完整展开。d011 尚无 P09 接收端。

## 连续录像

以相同参数换输入和输出路径。素材来自同一试玩宿主，按 60 步每秒输入，每两步实录一帧。连续录像以外的单项试招和接缝另起内存局。

| 输入 | 起点 | 核对 |
| --- | --- | --- |
| first.keys | P21 d400 | 开战、换阶段、胜后确认、东口转场、亲自领招、跃起放波、击铃升台 |
| passage.keys | P21 d400 | 战前从井口退回小镇再进入 |
| return.keys | P18 d401 | 未领招退回战场再折返，避免重复战斗与结算 |

专项回归使用 production 中的 tests/tide_wave.gd、tests/room_play_p21.gd 和 tests/room_play_p18.gd。P21 测试从小镇实走获取进入许可，P18 测试可读取其送出的抵达槽另测存档恢复和失败回滚。

## 二阶段对照

同一 P21 d400 起点换用 `second.keys`，共 1496 步。主片持续命中，巡航机换阶段时即被打倒。这份输入留下两次抛射的时间，玩家分别避开后再打倒。补片为第 500 至 1219 步的连续原速画面。两条路线都在确认时结算 45 金币并进入 P18。

若录制带调律台领取的片段，需要让录制节点在游戏树暂停期间继续处理渲染。送审包内的 `build/tide/film/continuous.gd` 设置 `record.process_mode = Node.PROCESS_MODE_ALWAYS`，没有跳过领取画面。
