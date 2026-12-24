# P06 第 166 帧接触复核

**REJECT（第二段下降期间的壳顶接触）**。此结论更正 `gameplay-review.md` 甲虫段的范围。原录像显示一次短促的空踩，复跑确认玩家在旧壳顶清零落速，下一拍还能触发起跳。可改变动作，不能仅修画面。原路线仍能走通，暂未见软锁；高台、短台与坑底的静止支撑结论保持。

## 同版与观看方法

原 `take2/beetle/before.commit` 为 339c0da16，复跑 HEAD a54a8cd53 的 production、tools/m55 与原提交无差异，`sha256sum --check --quiet build/m55/take2/beetle/before.sha256` 返回 0。以原 `route.json`、同版 Godot 4.7.2 gunman_sd1、60 Hz 物理、30 fps 固定帧率运行正式房间的手势回放。原路与首次复跑共 669 tick，x、y、方向、HP、金币逐项最大差值均为 0；加跳分支至 tick 394 也一致。驱动继承 `res://tests/m5/take.gd`。两次均 headless，无真人操作或试听。

basis = frames。segment = `build/m55/media/beetle.mp4` 帧 159–170（从零计），局部图 `build/m55/gameplay/ct1.jpg` 按行阅读。notes = 帧 165 尚在下落，166（第三排中图，5.53 s）腿切成跑姿，脚下有尘，靴底和背杆之间仍有背景；167 又悬起。按 60+166×2 从 tick 392 附近查，两帧间只有 tick 394 出现落地判定。未将视频帧号当成物理 tick。

## 接触证据

坐标向下为正，脚底为玩家中心 y+18，壳顶为 Shell/CollisionShape2D 中心 y−1。尺寸见 `gameplay/ct/jump/log`，原路命中记录见 `gameplay/ct/log`。

| tick | 脚底 | 当拍壳顶 | 间隙 | 竖直速度 | grounded_contact |
|---|---:|---:|---:|---:|---|
| 393 | 1471.498 | 1480.161 | 8.663 | 606.667 | false |
| 394 | 1480.086 | 1486.047 | 5.961 | 0 | true |
| 395 | 1480.808 | 1492.626 | 11.818 | 43.333 | false |

tick 394 的 slide collision 明确命中 ShellBeetle/Shell，法线向上，命中 y=1480.161，正好是 393 的壳顶。判定后仍相隔 5.961 世界单位，按 zoom 1.6 换算约 9.5 画面像素，未把该数当作靴子美术轮廓的直接测量。同期甲虫为 drop、未 pinned。对照 tick 271、342、481，静止承重时脚底与壳顶间隙均不到 0.08。

只在 tick 395–405 增加跳键，tick 395 立即以 vy=−622.667 起跳，405 的中心 y=1352.841，原路同刻 y=1509.753。故这次额外落地有可观察的操作结果。未测真人能否稳定利用或因此跳过线路。

## 复现与回归

下列脚本文件留在 `build/m55/gameplay/ct/`。在仓库根运行，D 取新的绝对输出目录，每次使用独立目录。

```bash
D=$(mktemp -d "$PWD/build/m55/gameplay/recheck.XXXXXXXX")
mkdir -p "$D/data"
cp build/m55/take2/beetle/route.json "$D/"
S="$PWD/build/m55/gameplay/ct/contact.gd"
M5_ROOM=P06 M5_MODE=beetle M5_OUT="$D" GUNMAN_DATA_HOME="$D/data" \
  bash tools/godot.sh --headless --fixed-fps 30 --path production --script "$S" --quit-after 800 >"$D/log" 2>&1
```

第二次把 S 改为 `$PWD/build/m55/gameplay/ct/jump/jump.gd`。建议先使壳的实际位置和玩家碰撞求解使用同一拍的位置。若设计只允许在落定处踩背，可在空中下降段关闭壳顶支撑，着台恢复。复查整个 drop 及 hop 段，不能只把这一拍移到下一拍；若仍有借力，需核实当拍脚底实触，另确认中途停背、坑底再上背和离坑均保留。
