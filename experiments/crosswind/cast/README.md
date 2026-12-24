# 晒帆坳的两只追兵

两只飞虫共用 `flight.gd`。横甲从身后贴齐玩家高度，俯冲甲从上方追到玩家头顶。岩翼挡路时，飞虫用身体碰撞范围试探翼角之间的通路。能看见玩家、身体已进入镜头时才收翼锁向。横甲还要等撞击面进入镜头。预告持续 0.62 秒，收翼之后再闪开，它会沿原线冲到底。

- 横甲撞上第一道闸的齿面才会卡住。可从岩端落下，也可在门脚引它贴地冲来后跳起。
- 横甲被击破且玩家越过短颈后，俯冲甲才苏醒。把它引到两翼之间，等地面亮起再向侧面避让。普通岩面只会让两只飞虫弹回。
- 预告和实撞都取实际碰撞体的表面坐标。真正撞齿后，飞虫会一直露腹。两只都可从侧面命中，归一化方向的水平分量绝对值至少为 0.23。俯冲甲还会露出顶部，可从上方竖直或斜向下击破。一次有效命中开对应的闸，留下可从下方穿过的平顶壳。两闸全开后仍需靠近右岸控制台按 W 确认。

`../mechanics.gd` 用生产工程的 EnemyFactory 创建空中身体，替换本场的行为与外观。冲刺接触交给 DemoContactEmitter。甲壳拦下的命中只触发提示，软腹命中交给 FrameDamagePolicy 和 HealthState 结算。`feedback.gd` 复用 EnemyFeedback01 与命中碎片。普通回入保留卡齿、空壳和开门结果，R 重新开始。所有改动仅在本实验生效。

在仓库根目录运行 `bash experiments/crosswind/run.sh sim grey show` 可检查两次锁定、反弹、嵌合、击破与终端确认。将路线换为 `miss` 检查贴底受伤和右门拦截，换为 `return` 检查回访。

## 同一嵌合位置的三次击破

`angles.json` 只保存实走输入和预期。以下命令在仓库根目录运行，把 `down` 换成 `diag` 或 `side` 可分别重放左上斜击、同高侧击。

```bash
CW_PROBE=$(python3 -c 'import json; a=json.load(open("experiments/crosswind/cast/angles.json")); print(json.dumps(a["approach"]+a["down"]["inputs"]))')
CW_PROBE="$CW_PROBE" bash experiments/crosswind/run.sh sim grey probe
```

三次都在第 772 帧卡入 x≈1523.55 的齿槽，玩家保持 5 HP。正下击破能借反冲落回右翼，左上斜击回到左翼，同高侧击退入左坑。每次击破都在同一物理帧开启第二道闸，最终出口仍锁着。核对 `build/crosswind/grey-probe-sim/events.json` 的 `embed`、`defeat` 和 `inputs.csv` 的落地中心。输入采样早于当帧伤害结算，下一行才显示扣血。横甲的弱点在侧面，从正下方竖直向上打仍触发护甲。
