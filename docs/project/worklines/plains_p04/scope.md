# P04 动态灰盒

**八房试玩已接通，P04 动态灰盒内部验收通过，待用户审核。** [私有审核页](https://plains-p04-landing.zhipijun1996.chatgpt.site)已发布。云端预览中继未接通，未在手机上实测。

用户本轮要求

> 继续开发关卡灰盒，开始p04的设计，玩家已经经历了教学，下方隐藏入口，关卡横向挑战，主要引入地刺限制玩家落脚点

本轮只做 P04 动态灰盒。P04 正式美术、P11 改动和默认战役替换均未获授权。M12.8 已通过。[M12.13](../plains_m12/production.md) 的七房统一入口、两处接缝与五房《晨潮》美术仍待用户审核。

## 接续

- 在仓库根目录运行 `python3 tools/m9/journey.py status` 和 `python3 tools/m9/journey.py room P04` 核对进度。已批准的 M9.1 区域规划保留原版。首稿只发匿名材料。
- 按[单房队列](../../room_queue.md)进行体验单稿，集中打磨实机走法。队列与各项验收记录按下节恢复。
- 首访从 P03 经 d003 进入，向左经 d004 到 P05。用基础动作验证横向过刺、落脚选择及失误恢复。收藏与下方入口可独立发现。d010 靠近揭示，未制作的 P17 留待双向接通后补验。
- 按[灰盒验收](../../grey_gate.md)核对同版动态证据、独立首遇与各项独审、两侧实际过缝及美术可实现性。总监裁决后送用户审核，等本版明确批准再交接。

## 八房试玩与复测

基线 `4975ff151`，锁包 `world-room-model-45`。本轮 [P04 房源](../../../../production/rooms/play/P04.json) 摘要前十位为 `4fc3648d92`。沿用[统一试玩](../../../../production/rooms/play/README.md)，从 P03 向左经 P04 可到 P05，两侧可返回。默认 `causeway` 画出实体踏面、栅板和六段地刺，F6 切几何层。日志的 `formal` 表示默认层。P04 尚未进入正式美术制作。

[按键、完整摘要与复现命令](../../../../tools/room_play/p04/README.md)使用 Godot 4.7.2，固定 60 Hz，帧号从零开始，无壁攀。按键走正常控制器。定位专项单独统计。

- 主路从右口起步，第 725 帧切入 P05，保留 5 心。反向第 746 帧切入 P03。失误样本在第 72 帧触刺扣 1 心，第 92 帧回右口。主路录像结束于切房过渡，落地和继续操作另看接缝录像。
- 取物样本第 291 帧站稳主动领 TG01，未揭井。探井样本第 570 帧记录发现，未领齿轮。d010 越线后回井内左台，可重新向上跳。上行样本单独从左台起步，未验证 P17 跨房。
- 房内专项 32 项通过，覆盖伤害、重试、领取、发现与拒写。接缝专项 139 项通过，含 d003、d004 双向过门、偏轴与回退及 d010 本侧边界。未覆盖默认战役迁移、全历史回放或真机手感。

## 验收证据恢复

同版证据包为本文同目录的 `review.zip`。使用同版代码，在仓库根目录确认 `build/p04-job/` 不存在或为空后执行。已有工作目录请保留，另用干净副本恢复，避免混入不同版本。

```sh
unzip -n docs/project/worklines/plains_p04/review.zip
python3 tools/work_room_queue.py build/p04-job/queue status
python3 tools/work_spatial.py build/p04-job/group status
python3 tools/work_grey_gate.py build/p04-job/group status
```

构建指纹前十二位为 `b1cb5454cb5c`。在 `build/p04-job/v1/` 核对 `panorama.png`、`main.mp4`、`hit.mp4`、`gear.mp4`、`side.mp4` 与同名 `.capture.json`。两门往返见 `seams/`，逆行与井内上返见 `walk/`。玩法、美术、制前核验与质量主审均通过，质量主审覆盖右口至左口连续 746 帧。职责复核与总监裁决通过。`build/p04-job/final.json` 记录 `stage=await_user`、`art=blocked`。

**全局普通房检查未通过。** `check_ordinary_rooms.py` 报 P09 的 `runtime` 和 `recovery` 旧记录与当前文件不符。两项指纹所含输入文件相对 `HEAD` 均无差异，本轮未刷新 P09 记录。`check_content_channel.py`、`check_docs.py`、`check_quality.py` 和 `work_knowledge.py check` 通过。空间流程测试 19 项通过。
