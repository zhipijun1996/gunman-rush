# 首醒、双孔桥与两条支路

本次用 Godot 4.7.2 复验 `opening` 和 `through`，其余四条沿用 `b62f10457` 的复验记录。双向看 P04 时，`through` 从 P01 首醒连续走过右岸、桥下、西口和 P05 风井，`reverse` 从 P05 西口拿币后沿桥下往回走到 P03。两条都保留了进桥前和出桥后的实走。

| 文件 | 启动参数 | 连续房间 | 步数 | 原速时长 | 站稳时持有 |
| --- | --- | --- | ---: | ---: | --- |
| [through.keys](through.keys) | P01 wake | P01 → P02 → P03 → P04 → P05 → P06 | 3768 | 62.80 秒 | 5 币 |
| [reverse.keys](reverse.keys) | P05 left | P05 → P04 → P03 | 1546 | 25.77 秒 | 6 币 |
| [opening.keys](opening.keys) | P01 wake | P01 → P02 → P03 → P04 | 2562 | 42.70 秒 | 5 币 |
| [well.keys](well.keys) | P19 top | P19 → P20 → P19 → P02 | 2290 | 38.17 秒 | TG03 |
| [wind.keys](wind.keys) | P05 right | P05 → P06 | 445 | 7.42 秒 | 0 币 |
| [west.keys](west.keys) | P05 left | P05 → P04 | 721 | 12.02 秒 | 6 币 |

每条单独启动，初始 5 血、0 币、无齿轮，P01 空手首醒，其余从所列原生入口持普通枪起步。无额外能力，全部路线全程 5 血。只有 `through`、`opening` 从首醒走来。P04 到 P05 的实际落点比 `P05 right` 起步低 120 像素，长线保留了爬回上台的跳跃，不能直接接 `wind` 的输入。

## 复跑

在已经导入资源的同版仓库根目录运行下列 Bash。每局用独立主目录，输出逐步 JSON 和日志。引擎接受 JSON 按键段，每段首项为物理步数，L/R 移动、J 跳跃、D 下穿、F 射击、E 交互。D/F/E 只在段首触发，F 的可选两项是瞄准方向，省略时向下射。相邻同键段可能包含再次按下的动作。

```bash
set -eu
out=$(mktemp -d)
replay_sunrise_opening() {
    mkdir -p "$out/home-$1" "$out/tmp-$1"
    HOME="$out/home-$1" TMPDIR="$out/tmp-$1" godot --headless --fixed-fps 60 --resolution 1280x720 \
        --path production --script res://game/room_play/run.gd -- "$2" "$3" \
        "$PWD/tools/room_play/sunrise/opening/$1.keys" "$out/$1.json" world capture > "$out/$1.log" 2>&1
}
replay_sunrise_opening through P01 wake
replay_sunrise_opening reverse P05 left
replay_sunrise_opening opening P01 wake
replay_sunrise_opening well P19 top
replay_sunrise_opening wind P05 right
replay_sunrise_opening west P05 left
echo "$out"
```

## 用旧输入复现碰撞

发行标签 `plains-dawn-playtest.1` 下同目录的 `opening.keys` 和 `through.keys` 保留了原按键。在当前版本执行下面的命令，可用发行时的 `through.keys` 验证碰撞。

```bash
out=$(mktemp -d)
git show plains-dawn-playtest.1:tools/room_play/sunrise/opening/through.keys > "$out/original.keys"
HOME="$out" TMPDIR="$out" godot --headless --fixed-fps 60 --resolution 1280x720 \
    --path production --script res://game/room_play/run.gd -- P01 wake \
    "$out/original.keys" "$out/original.json" world capture > "$out/original.log" 2>&1
echo "$out"
```

旧输入在 t1817 原地等 49 帧。西侧鸟冲到花旁收势后仍然活着，玩家随后从它身上穿过。修复前这条路线满血到达 P06。修复后同一组输入在 t1890 碰到鸟身，扣 1 血并被弹开，后续落脚改变，t2580 回到 P02。两次都跑满 3768 帧。

当前两条首醒路线把这 49 帧换成向右上射击、向右走回起跳位置、站定。也可以等鸟飞回再跳。把旧输入的等待延长到 149 帧，实测 3868 帧后仍以 5 血、5 币到达 P06。

## 定位

`t` 从 0 起算，除以 60 得秒数。下表的两个时间依次表示首次记录新房、转场结束并落地。复跑仅采集正式跟随镜头下的状态轨迹，未录制影片或声音。

| 路线 | 动作与转场 |
| --- | --- |
| opening、through | t102 首醒落地，232 取枪，371 右射开路，557 下射登高。P02 为 912 / 940，1318 向右射击，1321 击倒蓄势中的鸟，1379 收到 5 币。P03 为 1616 / 1644，1817 右上射击，1823 击倒预警中的西侧鸟。P04 为 2475 / 2503。两条前 2562 步轨迹一致。 |
| through 后段 | P04 下路 t2932 向下射击，借反冲回到桥面。P05 为 3275 / 3303，3350 起跳，3429、3464 两枪过东侧风口，3621 在中间风井下射，3652 落上井口。P06 为 3690 / 3715。 |
| west、reverse | t304 交互，323 领 6 币。P04 为 653 / 681。reverse 从 701 继续往右，1037 下穿至桥下，P03 为 1445 / 1473。 |
| well | t463 踩板，535 落上伸出的踏板，564 上穿、624 下穿盖口。P20 为 777 / 801，1081 落上摆篮，1182 交互拿到 TG03，1322 乘篮返回。P19 为 1607 / 1639，P02 为 2229 / 2255，齿轮一直随身。 |
| wind | t106 下射、141 斜射，在东侧哨兵右侧落脚，185 跳过哨兵，298 借中间风井下射，329 落上井口。P06 为 367 / 392。 |
