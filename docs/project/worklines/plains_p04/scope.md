# P04 动态灰盒

**P04 v3 动态灰盒已通过同版独审和总监裁决，待用户审核。** [私有审核页](https://plains-p04-landing.zhipijun1996.chatgpt.site)已更新，可直达[取物实录](https://plains-p04-landing.zhipijun1996.chatgpt.site/#gear)、[整房图](https://plains-p04-landing.zhipijun1996.chatgpt.site/#overview)和[路线](https://plains-p04-landing.zhipijun1996.chatgpt.site/#route)。云端预览中继超时，尚未验证手机真机。队列停在 P04，未获准制作正式美术或换房。

用户初次要求

> 继续开发关卡灰盒，开始p04的设计，玩家已经经历了教学，下方隐藏入口，关卡横向挑战，主要引入地刺限制玩家落脚点

用户看过 v1 后要求局部修改，原版记录为 `hold`。

> 上方空间没有利用好，我期望齿轮需要经过更难的地刺登高挑战。还可以放一些远程怪物进一步压缩走位

用户看过 v2 后指出左上空置、怪物站位不合适，要求先推敲人物移动路线，再重做整个上半区，保留作者的创作空间。反馈原文见 `build/p04-job/v3/user.json`，对应 v2 的 `hold`。

本轮只做 P04 动态灰盒。P04 正式美术、P11 改动和默认战役替换均未获授权。M12.8 已通过。[M12.13](../plains_m12/production.md) 的七房统一入口、两处接缝与五房《晨潮》美术仍待用户审核。

## 接续

- 在仓库根目录运行 `python3 tools/m9/journey.py status` 和 `python3 tools/m9/journey.py room P04` 核对进度。已批准的 M9.1 区域规划保留原版。首稿只发匿名材料。
- [单房队列](../../room_queue.md)保留原下路体验单稿，`count=1` 对应这份历史委托。v3 按本轮授权另由两位作者独立构思上半区路线骨架 01、02，见 `v3/routes/`。
- 首访从 P03 经 d003 进入，向左经 d004 到 P05。用基础动作验证横向过刺、落脚选择及失误恢复。收藏与下方入口可独立发现。d010 靠近揭示，未制作的 P17 留待双向接通后补验。
- 按[灰盒验收](../../grey_gate.md)核对同版动态证据、独立首遇与各项独审、两侧实际过缝及美术可实现性。本版已送用户审核，等明确批准再交接。

## v3 从桥翼登高到左龛

基线 `009725e7c`，[房源](../../../../production/rooms/play/P04.json)摘要前缀 `63180757e8`，视图 `bcdfb94292`。构建指纹 `60963ba75952afea63127518f7c3de37599ef49c7ff019d622446836050f80bd`，见 `v3/final.json`（`stage=await_user`、`user=pending`）。以下证据路径相对 `build/p04-job/`。

**为什么选 01。** v2 把攀登和领奖收在桥上方，左上方缺少让人继续走的目标。两位作者先各自勾出[移动路线骨架](../../../bible/room_authoring.md)，再推敲台面和敌位。单房总监选了 `v3/routes/01.md`。玩家从两翼起攀，在桥心折返越刺，先从飞敌下方抢过，再回身开枪借反冲向西跨刺。即使先清敌，左上仍要越拱顶、向下收脚、再挑高领物。详见 `v3/direction.md`。作者可以调整路线、留白、落点和射角，图上的点位只供推演。

**从图到实走。** 下层保留六段刺，上层增加七段。桥翼脚面 y835，经桥心 y595、东台 y428、登顶台 y254 到窄脚 y302。越过飞敌后上拱顶 y164，俯冲收在 x592–698、y319 的低台，再到左龛。齿轮锚点 (152,185)，站稳后主动领取，下穿落回 y505 的门栅。左门栅直冲最高脚底约 y201，差约 16 像素。两次离沿斜冲没抢到低台，未穷举所有捷径。东脚竖冲可省桥心一折。失去低台时实测可落在下方宽地面。

- 飞羽铃哨 `wing` 固定在 (1390,156)，9 血，索敌 580，平飞弹程 462。普通视野宽 800。t453 画外起手，t460 被刺座遮挡取消，没有出弹。t521 再次预警时射手和落点同屏，0.65 秒后发出三枚扇形弹。留敌短跳能穿过，回身枪打偏也能越刺。多按 8 帧会撞敌。晚 50 帧起跳可能在 t592 中弹、t608 落刺，隔 16 帧扣两心，回右门。
- `species.d44f4f270319` 从单发改绑 `enemy.fan_sentry`，将来装配同物种也用飞羽行为。未查到其他已装配的同物种实例。无增益时掉四枚各 5 金，共 20 金，比 v2 多 15 金。拾取后才入账，击杀、TG01 和探井各自独立。核验见 `v3/system.md` 和 `v3/core/`。
- 10 组下路和门段回放共 3893 步，与 v2 同输入的位置、镜头和状态一致。房内专项 61 项、接缝 139 项。定位专项与连续输入分别留证。d010 仅验本侧回退，未验 P17 跨房。此前 P09 旧记录不符的问题不在本轮范围。
- [按键与复现命令](../../../../tools/room_play/p04/README.md)使用 Godot 4.7.2、60 Hz。独立试玩运行 `godot --path production --script res://game/room_play/run.gd -- P04 right`。同版重载已验。按宿主校验，旧 m13 槽若当前或缓存含旧 P04 布局，会拒载且不迁移。未实际加载旧槽，保留原档即可。

### 终审保留的观察项

- 手机复核优先看停步观察后再跳是否频繁触发中弹后落刺。上述晚跳样本在约 0.27 秒内扣两心，击退后几乎来不及修正。若经常发生，重开这段打磨。
- t453 的画外预警虽被取消，仍会请求警示音。t675 另有一次画外追射，取物路线已在弹程外，回头时未验。录像无声，未实听预警。
- 首遇抽帧能看懂领奖结果，但没能确认按键。键鼠试玩时在左龛站稳后按 W 或 ↑ 主动领取，取物片尾仍在 P04。质量主审与专业独审使用游戏内按键回放，总监依据抽帧和 60 Hz 轨迹裁决。详见 `v3/director.json`。

### v3 恢复

在同版代码的干净副本中，从仓库根目录依次执行。先解 v3 包，再用 `upper.zip` 补齐 v1、v2 历史证据。`-n` 保留先解出的本版队列与封存记录。

```sh
unzip -n docs/project/worklines/plains_p04/crossing.zip
unzip -n docs/project/worklines/plains_p04/upper.zip
sha256sum --quiet -c build/p04-job/v3/seams/sources.sha256
python3 tools/work_room_queue.py build/p04-job/queue status
python3 tools/work_spatial.py build/p04-job/group status
python3 tools/work_grey_gate.py build/p04-job/group status
```

`v3/panorama.png` 为整房图，`gear.mp4` 是取物全程，`press.mp4` 和 `fire.mp4` 从 t450 开始对比停步与反击，`main.mp4` 走下路。无声原速录像的时码见 `v3/capture/README.md`。实走边界见 `v3/probes.md`，下路和接缝另见 `v3/walk/`、`v3/seams/`。

## v2 历史记录 · 登高、远程压制与下撤

基线 `1df11930b`，房源 `9701364c75`，灰盒视图 `1acb352e08`，构建指纹 `7c6c4a2d068e`（均为前缀）。从根目录执行 `godot --path production --script res://game/room_play/run.gd -- P04 right` 即可独立试玩。该命令只用内存，保留原槽。m13 同版可正常重载，旧存档若当前房间或缓存含旧布局 P04 会拒载。

历史包内 `v2/gear.keys`、`v2/press.keys`、`v2/fire.keys` 和 `v2/probes/cskip.keys` 使用 Godot 4.7.2、60 Hz，无壁攀。以下为已知输入，时间从第 0 帧起算。

- 从桥翼登高 663 像素到 TG01。绕开哨兵的 `gear` 第 667 帧主动领齿轮，第 846 帧下穿落到西岸，保留 5 心。`press` 多停 43 帧，中弹扣 1 心并被推向右缘。`fire` 留出后坐距离击杀哨兵，第 710 帧领取。`cskip` 可从中刺左台斜冲直达齿轮台，省去一处落脚。
- 下路与井内样本未触发哨兵攻击。10 组共 3893 帧与 v1 同输入位置、过门、受伤和事件一致。房内专项 49 项、接缝 139 项、试玩工具测试 24 项通过。专项含定位和指定伤害，实走只输入按键。未验证 P17 跨房或手机手感。

**审核时留意两处。** 从齿轮台直接下穿时，西岸落点要到下降途中较晚才进入视野。熟练玩家可在中刺左台 C 的左缘起跳，向右下射击，借反冲越过 D 直达齿轮台 E。实走样本 `cskip` 第 474 帧落在 E 右沿。

### v2 单独恢复

仅复核 v2 时使用 v2 代码，在仓库根目录的干净副本中执行。已归档完整证据，只需同目录的 `upper.zip`，不要叠加 v1 历史包。已有 `build/p04-job/` 时另用干净副本。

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
