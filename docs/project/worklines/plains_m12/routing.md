# M12.13 · 合流后的工程派工

[当前授权](scope.md) · [七房范围与实证](production.md) · [接入与复测命令](../../../../production/rooms/play/README.md) · [按改动范围派工](../../dispatch.md#按改动范围派工)

首创、初选、首遇与盲审沿用专用入口。胜出合流后才查工程库。保留作者提出新机制、怪物或组合的空间。质量优先，不按复用率、案数或 Token 评优。

## 判断谁要改、谁要复测

从仓库根目录执行。调度用 `catalog.py` 找房源，按每个实际改动重复传 `--changed`。下列四条分别查局部表现、开盖踏板、原版房装配和共享入口。

```sh
python3 tools/room_play/catalog.py
python3 tools/room_play/brief.py engineer --changed production/game/room_play/views/waterside.gd
python3 tools/room_play/brief.py engineer --changed production/game/room_play/library/latch_step.gd
python3 tools/room_play/brief.py integration --changed production/rooms/plains/p07/room.gd
python3 tools/room_play/brief.py integration --changed production/game/room_play/run.gd
```

- 看 `impact` 与 `rooms` 核实际消费者。`reuse` 只供查找。灰盒组件路径相对 `production/game/room_play/`，原版装配路径相对仓库根目录。实际输入以 `read` 为准，含一份流程、一个技能和命中文件。`sha256` 仅标识这些输入。队列自动附角色入口时不重复投递。
- `engineer` 管机关和接入，`enemy` 查敌人行为与外观，`integration` 跑联测，`system_review` 在允许揭示后查接入边界。派发时只补本职目标、不可损失的体验、可变处、写集与交付证据。缺源文件可用 `--include` 补读，不能据此扩大复测。需要时拆给各专业，不把源码和长日志集中到主调度。
- **核完整的 `checks`。** `replay` 只管前三房，含失败、回程、去敌对照和相关连续输入。P05、P19 另跑原包回放。P02、P05 或 P19 改动会触发支路专项。P06、P07 另跑原版专项和切景测试。旧档案回放使用 legacy。七房正式入口按影响另跑 room_play_world_parts、room_play_world_seams 和 room_play_world。涉及门口的改动另按[灰盒验收](../../grey_gate.md)核两侧。单房 `replay` 为空时仍看 `checks`。加 `--run` 在临时 HOME 执行，涉及支路用 `--branch-out "$(mktemp -d)"` 保留新报告。`missing_replay` 非空先补证。
- `shared_or_unknown` 扩到全部登记房。移除、迁移或改绑后核旧消费者，必要时用仍存在的宿主源文件加 `--all`。改门要实走两侧。另查登记外的战役、奖励、存档等消费者。新增组件同步维护 `components` 和测试。加房需登记适用专项。独立布景按 `ART` 与 `Landscapes` 找实际使用房。改灰盒会跑 `room_play_art`，还要核对实际画面。工具不能证明首读、视觉或手感。
- 反馈先用 `work_feedback.py` 定位原任务与后继。核同版证据，只重做失效部分。给原作者问题、原反例和复测范围，改版后换人独审。改提示补首遇。主调度只取状态、版本、范围、证据位置、未测和下一步，失败附最小复现。原片、报告和原始日志留在交付处。

## M12.8 输入对照（历史）

上面四条 `brief.py` 命令分别加 `--measure` 可取现版用量。下表为 M12.8 旧基线。两列都计派工 JSON 和去重后的读集全文。整包另计全部试玩脚本、灰盒房源及 P06、P07 世界文档与原版房目录下的脚本。排除媒体、日志、任务说明、追问与模型输出。仅比较可见输入，未测真实 Token 账单或工时。

| 变动 | 读集文件数 | 按需字符 / UTF-8 字节 | 整包字符 / UTF-8 字节 | 涉及房间 |
| --- | ---: | ---: | ---: | --- |
| 西下提示 | 6 | 26,579 / 28,629 | 334,693 / 336,867 | P02 |
| 开盖踏板 | 6 | 20,854 / 22,904 | 334,205 / 336,379 | P19 |
| 原版连战装配 | 5 | 14,326 / 15,448 | 333,799 / 335,045 | P07 |
| 共享入口 | 13 | 58,308 / 59,474 | 335,770 / 337,016 | 全部七房 |

复核登记、复用与派工用 `python3 -m unittest discover -s tests -p 'test_room_play_*.py'`。
