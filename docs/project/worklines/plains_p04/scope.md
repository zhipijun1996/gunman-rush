# P04 动态灰盒

**P04 v2 动态灰盒各项独审和总监裁决均通过，待用户审核。** [私有审核页](https://plains-p04-landing.zhipijun1996.chatgpt.site)已更新至 v2。云端预览中继不可用，未在手机真机上验证。尚未批准正式美术，队列仍停在 P04。

用户初次要求

> 继续开发关卡灰盒，开始p04的设计，玩家已经经历了教学，下方隐藏入口，关卡横向挑战，主要引入地刺限制玩家落脚点

用户看过 v1 后要求局部修改，原版记录为 `hold`。

> 上方空间没有利用好，我期望齿轮需要经过更难的地刺登高挑战。还可以放一些远程怪物进一步压缩走位

本轮只做 P04 动态灰盒。P04 正式美术、P11 改动和默认战役替换均未获授权。M12.8 已通过。[M12.13](../plains_m12/production.md) 的七房统一入口、两处接缝与五房《晨潮》美术仍待用户审核。

## 接续

- 在仓库根目录运行 `python3 tools/m9/journey.py status` 和 `python3 tools/m9/journey.py room P04` 核对进度。已批准的 M9.1 区域规划保留原版。首稿只发匿名材料。
- 按[单房队列](../../room_queue.md)进行体验单稿，集中打磨实机走法。队列与各项验收记录按下节恢复。
- 首访从 P03 经 d003 进入，向左经 d004 到 P05。用基础动作验证横向过刺、落脚选择及失误恢复。收藏与下方入口可独立发现。d010 靠近揭示，未制作的 P17 留待双向接通后补验。
- 按[灰盒验收](../../grey_gate.md)核对同版动态证据、独立首遇与各项独审、两侧实际过缝及美术可实现性。总监裁决后送用户审核，等本版明确批准再交接。

## v2 登高、远程压制与下撤

基线 `1df11930b`，房源 `9701364c75`，灰盒视图 `1acb352e08`，构建指纹 `7c6c4a2d068e`（均为前缀）。从根目录执行 `godot --path production --script res://game/room_play/run.gd -- P04 right` 即可独立试玩。该命令只用内存，保留原槽。m13 同版可正常重载，旧存档若当前房间或缓存含旧布局 P04 会拒载。

[按键与复现命令](../../../../tools/room_play/p04/README.md)使用 Godot 4.7.2、60 Hz，无壁攀。以下为已知输入，时间从第 0 帧起算。

- 从桥翼登高 663 像素到 TG01。绕开哨兵的 `gear` 第 667 帧主动领齿轮，第 846 帧下穿落到西岸，保留 5 心。`press` 多停 43 帧，中弹扣 1 心并被推向右缘。`fire` 留出后坐距离击杀哨兵，第 710 帧领取。`cskip` 可从中刺左台斜冲直达齿轮台，省去一处落脚。
- 下路与井内样本未触发哨兵攻击。10 组共 3893 帧与 v1 同输入位置、过门、受伤和事件一致。房内专项 49 项、接缝 139 项、试玩工具测试 24 项通过。专项含定位和指定伤害，实走只输入按键。未验证 P17 跨房或手机手感。

**审核时留意两处。** 从齿轮台直接下穿时，西岸落点要到下降途中较晚才进入视野。熟练玩家可在中刺左台 C 的左缘起跳，向右下射击，借反冲越过 D 直达齿轮台 E。实走样本 `cskip` 第 474 帧落在 E 右沿。

## v2 恢复

使用同版代码，在仓库根目录的干净副本中执行。已归档完整证据，只需同目录的 `upper.zip`，不要叠加 v1 历史包。已有 `build/p04-job/` 时另用干净副本。

```sh
unzip -n docs/project/worklines/plains_p04/upper.zip
sha256sum --quiet -c build/p04-job/v2/seams/sources.sha256
python3 tools/work_room_queue.py build/p04-job/queue status
python3 tools/work_spatial.py build/p04-job/group status
python3 tools/work_grey_gate.py build/p04-job/group status
```

在 `build/p04-job/v2/` 查 `panorama.png`、`gear.mp4`、`press.mp4`、`fire.mp4`、`main.mp4` 和同名动态日志。登高对照见 `probes.md` 与 `probes/`，系统与存档核验见 `system.md`，双向接缝和下路逐帧对照见 `seams/`、`walk/`。`build/p04-job/v2/final.json` 记录 `stage=await_user`、`art=blocked`。

## v1 历史记录

基线 `4975ff151`，锁包 `world-room-model-45`。本轮 [P04 房源](../../../../production/rooms/play/P04.json) 摘要前十位为 `4fc3648d92`。沿用[统一试玩](../../../../production/rooms/play/README.md)，从 P03 向左经 P04 可到 P05，两侧可返回。当时默认 `causeway` 画出实体踏面、栅板和六段地刺，F6 切几何层。日志的 `formal` 表示默认层。P04 尚未进入正式美术制作。

v1 取物按键见历史包 `build/p04-job/v1/gear.keys`。当时使用 Godot 4.7.2，固定 60 Hz，帧号从零开始，无壁攀。按键走正常控制器。定位专项单独统计。

- 主路从右口起步，第 725 帧切入 P05，保留 5 心。反向第 746 帧切入 P03。失误样本在第 72 帧触刺扣 1 心，第 92 帧回右口。主路录像结束于切房过渡，落地和继续操作另看接缝录像。
- 取物样本第 291 帧站稳主动领 TG01，未揭井。探井样本第 570 帧记录发现，未领齿轮。d010 越线后回井内左台，可重新向上跳。上行样本单独从左台起步，未验证 P17 跨房。
- 房内专项 32 项通过，覆盖伤害、重试、领取、发现与拒写。接缝专项 139 项通过，含 d003、d004 双向过门、偏轴与回退及 d010 本侧边界。未覆盖默认战役迁移、全历史回放或真机手感。

### v1 归档恢复

v1 内部验收通过后收到上方返工反馈。历史包 `review.zip` 保留当时送审状态。切换至 v1 代码版本，在仓库根目录确认 `build/p04-job/` 不存在或为空后执行。已有工作目录请保留，另用干净副本恢复，避免混入不同版本。

```sh
unzip -n docs/project/worklines/plains_p04/review.zip
python3 tools/work_room_queue.py build/p04-job/queue status
python3 tools/work_spatial.py build/p04-job/group status
python3 tools/work_grey_gate.py build/p04-job/group status
```

构建指纹前十二位为 `b1cb5454cb5c`。在 `build/p04-job/v1/` 核对 `panorama.png`、`main.mp4`、`hit.mp4`、`gear.mp4`、`side.mp4` 与同名 `.capture.json`。两门往返见 `seams/`，逆行与井内上返见 `walk/`。玩法、美术、制前核验与质量主审均通过，质量主审覆盖右口至左口连续 746 帧。职责复核与总监裁决通过。`build/p04-job/final.json` 记录 `stage=await_user`、`art=blocked`。

**全局普通房检查未通过。** `check_ordinary_rooms.py` 报 P09 的 `runtime` 和 `recovery` 旧记录与当前文件不符。两项指纹所含输入文件相对 `HEAD` 均无差异，本轮未刷新 P09 记录。`check_content_channel.py`、`check_docs.py`、`check_quality.py` 和 `work_knowledge.py check` 通过。空间流程测试 19 项通过。
