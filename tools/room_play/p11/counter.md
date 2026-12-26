# 东岸同一只蚱蜢的两次接触

从 P11 东门 d013 独立起步。内存档，普通枪，满血 5，零币。仅使用走、跳和普通射击。以下为 60 Hz 物理步，从 0 计。

- 第 87 步向左上方开枪。第 94 步 `hopper_east` 在地面挡下，生命仍为 5。第 99 步向左弹起，第 131 步落回同一层。
- 第 154 步玩家从下层跳上岸，虫没有跟跳。第 203 步玩家在同一层起跳，虫蓄力，第 207 步离地。第 222 步向左上开枪，第 224 步空中命中，虫生命归零。第 237 步玩家落地，全程无伤。

在仓库根目录用 Godot 4.7.2 复放。去掉 `--headless` 并在末尾追加 `capture` 可看正式美术跟随画面，另加 `view=geometry` 可对照灰盒。

```bash
out="$(mktemp -d)"
godot --headless --fixed-fps 60 --path production --script res://game/room_play/run.gd -- P11 d013 "$PWD/tools/room_play/p11/counter.keys" "$out/counter.json" world
printf '%s\n' "$out/counter.json"
```
