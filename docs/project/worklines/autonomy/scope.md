# 自主协作与 P06 演练

基于 V45 main 的 1948a532f，分支 codex/autonomous-workflow。范围是[调度](../../dispatch.md)、角色与知识路由、独审、回收和隔离演练。V46 与正式游戏数据保持原样。试验回放见[操作说明](../../../../tools/studio_trial/README.md)。

## 交付与证据

主调度管理分工和证据，同区域总监保有创作取舍。原有 23 个技能加调度、整房构思、知识维护三个入口，22 个角色各有独立流程。临时试验的队列、运动轨迹、原始候选与录像留在 build/。试验材料不计入正式逐房认可和长期创作参考。

风铃平原 P06 沿用 2950 × 1700 的空间与四口。四个空白会话分别从自由、劳作、节奏和回访切入。首次无字观察发现四案均用吊台抬升。按总监意见另开一人补稿，替换一案并重新随机编号。决选中 01 连续两程偏重复，02 换乘突出但乘坐时间长，04 分路开闩值得试验。总监选 03《两响一长风》，保留两次起跳、候斗、反冲直达的节奏。独立美术方向在选定后才和地形合流。

| 轮次 | 独立观察或专项检查 | 处理 |
| --- | --- | --- |
| 首版 | 粮粒像危险火花。逆向等 425 帧未召回，右侧松手漏落 | 将粮粒与踏面分离，上站召回，固定踏面向右补 75 |
| 再审 | 新首遇与画面审核均把斜梁看成可走斜坡 | 去除连续假坡，重录同路线，再换首遇 |
| 最终影像 | 第三位首遇者能跟上楼梯和升斗，没再报告假坡。升起后才看出是吊斗 | 后续应复核登斗前的辨认和启动提示 |
| 专项 | 反冲直达，普通跳落救援板，落槽可零反冲脱出。持续右移仍会漏落 | 总监签试验结论，暂缓正式制作 |

观察者只看十二张按顺序抽取的实机画面。脚本通过原控制器执行，未验证真人触控、W/H、跨房切换或正式美术。两版的 12 与 14 个专项包含复现缺陷的对照，不代表 26 项设计全部通过。单房试验无法证明批量房间的趣味性。

实机首访三次录制各 395 帧。按先后顺序，录像 SHA-256 前 16 位为 `30dd332df639b5a7`、`d20683c2c7bc82cb` 和 `979fc5130ae860b0`。最终版与无头运行的逐帧轨迹一致。盲审消息由队列生成，实机工程师提供录像，调度者固化转交用的抽帧，另由独立会话核对哈希。

## 恢复与验证

```bash
python3 tools/dispatch.py status
python3 tools/check_docs.py
python3 tools/check_quality.py
python3 tools/work_knowledge.py check
python3 -m unittest discover -s tests -p 'test_dispatch*.py'
python3 -m unittest discover -s tests -p 'test_work_*.py'
python3 -m unittest discover -s tests -p test_context_navigation.py
python3 -m unittest discover -s tests -p 'test_quality*.py'
PYTHONPATH=tools python3 -m unittest discover -s tools/room_review -p test_production_gate.py
python3 tools/check_ordinary_rooms.py
python3 tools/check_content_channel.py
```

按回放说明可离线复跑首版与最终版。下一次若继续这间试验房，优先复测 P10 持续向右落井，解决回访者跌回场底的问题。先对照普通跳与反冲的路线收益，再决定是否进入正式制作。合并 PR 不等于批准该房。
