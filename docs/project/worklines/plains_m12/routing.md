# M12.5 · 合流后的工程派工

[当前授权](scope.md) · [迁移与复核](migration.md) · [按改动范围派工](../../dispatch.md#按改动范围派工)

**先自由构思，封稿后才查库。** 首创、初选、首遇与盲审沿用专用入口。创作者可舍弃旧解法，提出新机制、怪物或组合。合流时由专业作者判断能否沿用实例、参数或外观。若必须改行为，就另做变体或新组件，验证它和原版的差异。影响已批体验时交总监重裁。复用率、案数和 Token 都不作质量门槛。

## 从一次改动开始

从仓库根目录执行。每个实际改动列一次 `--changed`。以下三条分别查西下画面、共用装配和双鸟行为。

```bash
python3 tools/room_play/brief.py engineer --changed production/game/room_play/views/waterside.gd
python3 tools/room_play/brief.py engineer --changed production/game/room_play/library/setup.gd
python3 tools/room_play/brief.py enemy --changed production/game/room_play/library/fixed_dive.gd
```

- 调度用 `impact` 看每处改动的消费者。`reuse` 列本房已用组件，路径相对 `production/game/room_play/`，只提供按需查找的线索。实际读集看 `read`，含一份流程、一个技能和命中的文件。`sha256` 只标识这些输入。派发时另写目标、不可损失的体验、可变空间、写集和交付证据。用队列时角色入口自动附加，勿重复投递。
- `engineer` 处理机关与接入，`enemy` 查敌人注册和行为、皮肤，`integration` 用于工程联测，`system_review` 仅在获准揭示后查接入边界。缺依据时用 `--include` 补源文件。输入预算是定位重复的线索，允许扩大。采集、送审、专业独审和整程判断仍按原流程分人。
- `replay` 按归档入口取受影响房的全部独立用例，保留失败、移除敌人对照、回程与穿越该房的连续输入。直接执行返回命令。`--server --confirm` 对差异另起进程复核，保留原失败。缺单房证据会列入 `missing_replay`，须补测。回传范围、结果、证据位置和未测项，出现差异再附复现。
- `shared_or_unknown` 表示共享或无法归属的文件，扩至全部在用开场房。脚本只根据当下房源识别可选组件，新增槽位同步维护 `components` 与测试。移除或改绑组件时一并列原消费者房源。跨系统、改门线、不能排除间接影响时用 `--all`，另查开场以外的真实消费者和反例。技术回放覆盖不了视听和首读，改提示需另看同版画面和新首遇。

## 本轮输入对照

每条命令末尾加 `--measure` 可重算。两列都计同一派工 JSON（含换行）、角色入口和去重后的源文件全文。整包假设另发 `production/rooms/play/*.json` 与 `production/game/room_play/**/*.gd` 全集。统计字符数和 UTF-8 字节数，排除媒体、日志、任务说明、追问和模型输出。只比较可见输入，未测真实 Token 账单或工时。

| 本轮落点 | 读集文件数 | 按需字符 / 字节 | 整包字符 / 字节 | 回放范围 |
| --- | ---: | ---: | ---: | --- |
| P02 西下提示 | 6 | 25,764 / 27,814 | 137,243 / 139,351 | P02 17 条和连续 1 条 |
| 共用装配 | 7 | 21,321 / 23,371 | 137,427 / 139,535 | 三房全部 77 条 |
| P03 双鸟俯冲 | 6 | 19,838 / 21,244 | 137,327 / 138,791 | P03 58 条和连续 1 条 |

复核派工选择、复用实例、缺证与计数可运行 `python3 -m unittest discover -s tests -p test_room_play_brief.py`。
