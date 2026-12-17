# P06 甲虫修正复测 · 61896db08

**ACCEPT（仅原输入与抢跳分支的正式房间物理接触、让停和出坑）**。旧版在 tick 394 命中上一拍壳顶的反例已排除。现在 394 仍在下落，395 追到当拍壳顶才落地，跳键可在实际接触后生效。未删除下落途中借力的机会。两次复跑均出坑，全程 HP 5。

## 证据

按原 `build/m55/take2/beetle/route.json` 运行，另一分支仅在 395–405（含两端）加按跳键。两次各 669 tick。用场景内玩家和壳碰撞形状的全局坐标记录脚底、壳顶，另查 `is_on_floor()`、`grounded_contact()`、正上法线的 Shell 滑动碰撞和实际碰撞点。对照旧版两条轨迹，首次位置差异均在 394（比较阈值 0.1 世界单位）。

| tick | 操作与位置 | 复测结果 |
|---|---|---|
| 199–305 | 高台相遇，250 原地跳 | 199 起甲虫停，254 让开后甲虫继续，263–305 站在壳顶 y=1338 |
| 306–373 | 左跳，甲虫第一段下降 | 313 进入 hop，331 达短台进入 dash，334–373 停背，壳顶 y=1458 |
| 374–394 | 再次左跳，385 进入 drop | 393 脚到壳顶尚差 8.663，394 差 3.716，vy=650，未落地 |
| 395 | 下降中追上甲虫 | 脚底 1492.551、壳顶及命中点 1492.626。两路均实触并清零落速 |
| 396 | 不加键 / 加跳键 | 原路继续下落 vy=43.333，抢跳分支 vy=−622.667，均已离地 |
| 408–504 | 甲虫在坑底就位 | 408 进入 rest，原路 418、抢跳 436 落地，441 右跳，454–504 站在壳顶 y=1638 |
| 505–668 | 从坑底借背向右 | 532 到短台 y≈1482，573 到高台 y≈1362，619 到右路，最终均为 (2363.832,1231.925) |

两路逐拍检查均仅在 263–305、334–373、395、454–504 出现向上的壳顶碰撞。所有命中点 y 都与当拍壳顶 y 相同，脚底与当拍壳顶间隙最大 0.07471 世界单位。下降时的接触只有一拍，仍可在落到甲虫身上后立刻分离，不能一直等着被带下去。

## 版本与复跑

实跑前后 HEAD、下列 SHA-256 与生产文件汇总值一致。实跑时修正已包含在 `61896db088ddaf3f75e39e93ebae8587a5f81a2c`。日志和逐拍表在 `build/m55/gameplay/revision1/{no,yes}/{log,contacts.csv,trace.csv}`，no 表示原路，yes 表示加跳。版本清单见同目录上层 `before` 和 `after`。

```
9b005835f834a481443f2177e0ac00fe874054da20a5bec98929fe004c7cf959  production/game/enemies/behaviors/shell_beetle_behavior.gd
e27e92e06bbbd74cfebd44c82b4f0e9e5f40fc654af1ea9df1ca04ddd73f933f  production/tests/shell_beetle.gd
acd0e6d76e155c67f527fb9ea1ac2775fc98f3047a0444a84ed902fc95a8d33e  production/tests/m5/take.gd
cdffe32c6caaa7bdd3bb8005874886abe0cc1b477f307f779ab613f77d9deed5  build/m55/take2/beetle/route.json
ddd9c818fd88ee212d4986722b0de41b51c5bd4cafccfbf9cccad1b6b508f13f  /workspace/gunman-rush/build/m55/gameplay/revision1/check.gd
```

生产目录文件汇总 SHA-256 为 `5ff30118c334ece4d57912c17f9af1bab9eeed92909b0e8787908671c68c5b56`，按 `git ls-files --cached --others --exclude-standard -z -- production | sort -zu | xargs -0 sha256sum | sha256sum` 计算。

```bash
for j in no yes; do
  D=$(mktemp -d "$PWD/build/m55/gameplay/recheck.XXXXXXXX")
  mkdir -p "$D/data"
  cp build/m55/take2/beetle/route.json "$D/"
  EXTRA_JUMP=$j M5_ROOM=P06 M5_MODE=beetle M5_OUT="$D" GUNMAN_DATA_HOME="$D/data" \
    bash tools/godot.sh --headless --fixed-fps 30 --path production \
      --script "$PWD/build/m55/gameplay/revision1/check.gd" --quit-after 800 >"$D/log" 2>&1
done
```

Godot 4.7.2 gunman_sd1，正式 P06，物理 60 Hz。此次为无画面输入复跑。未审新版渲染、声音、真机触感和其他进场速度。旧版 `build/m55/contact.md` 仍保留旧版结论。
