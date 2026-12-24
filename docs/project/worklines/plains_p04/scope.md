# P04 双孔桥动态灰盒

用户通过上半区去架静态稿后委托“完成p04”。当前已接入[统一试玩](../../../../production/rooms/play/README.md)，[灰盒通过](catch-approved.json)。待其余房间灰盒完成后统一做美术。进入 P04 用 `godot --path production --script res://game/room_play/run.gd -- P04 right`，不指定槽位。旧试玩槽若当前房或缓存含先前布局的 P04，可能拒读，保留旧档。

[手机看整房与实录](https://05199d7b46e48191818c23069d88f14c--3000--preview.chatgpt.site/arch/) · 3450 × 1325 原图，录屏为真实引擎、60 Hz 按键回放、960 × 540、无声 30 fps。上路与双向直穿从起步录制，支路从 t416 开始，失足从 t372 开始。

## 工程与实走

- 按用户通过的 v3 去架重设计制作，房源 `c683868224ac`，灰盒表现 `dc61601f00`。下路、翼卫与 TG01 按去架稿。上层保留三段桥刺，移除悬空刺座，四枚原生刺轮定轴自转，统一判定半径 34。深色桥身按轮廓碰撞，浅色双拱与柱不挡人。井口接缝已消隐。
- 桥面接缝经实测校正。图纸把安全面截在 x1416，击败翼卫后两枚金币落进刺槽，人物站台上时最小纵距 52，超过拾取半径 46。踏面与刺槽分界改为 x1440。击败后能靠实际拾取收齐四枚 5 金币。
- 见[可复现输入](../../../../tools/room_play/p04/README.md)。实走中走下层可避开上路交战，上层可满血领取收藏后下穿回到西口，也能反击取币。t453 画外预警在 t461 中断，t522 再次预警。一次接触轮不强制送返，触刺才送返。
- 第一版 `cc1213d6e641` 的玩法独审退回东侧失足。top 和 highwheel 两条样本在不足一秒内穿过两轮落刺，从五心掉到两心。仅把 y428 单向板左端从 x2152 延至 x2040，右端固定。相同输入分别在 t527 与 t441 重新站稳，均剩四心。向左走出边缘仍会遇刺。原取物、反击收币与东侧直升输入复测未变。另试落板后调整位置，t644 可重新登顶。主动从桥心下穿仍可能先碰下轮再触刺。
- 版本记录见 `build/p04-job/catch`，首轮退回证据在 `build/p04-job/arch`。沿用原组与队列，先在隔离目录复现 `424b1c48e` 的 v4 暂停记录，再转入新版布局，重验现有三门。首轮临时卷写满影响了录屏、内容导入和 P17 的跨房存储，隔离重跑。首轮 P04 95 项、接缝 144 项、P17 149 项、共享部件 87 项和跨房接缝 70 项通过。内容通道按导入、目录、经济和房间专项分开跑，导入期间回收已用过的负例临时副本。返工后额外实走 19 组输入，房内 99 项、接缝 144 项、P17 149 项均通过。以上均为云端验证。
- `python3 tools/work_room_queue.py build/p04-job/queue status` 与 `python3 tools/work_grey_gate.py build/p04-job/group status` 核授权。旧版记录在下方，仅对应各自的代码与资料。

## 历史 · 上半区去架设计稿

**用户通过的是静态稿。** [手机原位对照](https://05199d7b46e48191818c23069d88f14c--3000--preview.chatgpt.site/p04-air/) · [两稿及核对资料](bridge-study.zip)

上一稿是双孔拱桥与弧架设计。新版保留桥、四枚固定轴刺轮和所有挑战位置，仅去掉右侧弧架、吊点、接合件和左右轮后的浅色背板。两张图均为 3450 × 1325 等比例构想。中央桥面、桥墩、落脚点、敌位、收藏、下路和开口均沿用带架稿。四轮按原地转动设想，尚未验证碰撞、时序或可达性。当时工程仍是旧灰盒。用户原话“p04可以了通过。”对应送审页新版 `site/after.png`（SHA-256 为 `ef503a0e58d15903a9fd89c6cf5088b6b3c78c8b538dd25ceb165aab2f409be0`）。本次以归档的 `design/after.svg` 为准。保留双孔拱桥、固定轴刺轮和三段挑战意图，实际运动与伤害须另验。当时 P17 仅有[首稿试验提案](first_draft.md)。

解压后 `design/before.svg` 是带架稿，`design/after.svg` 是本次送审稿。在解压目录用 `python3 run/verify.py` 比对两份源稿和像素变化。可从 `site/` 提供静态页面。用户本次明确允许实体平台按美术意图悬浮，桥墩只服务本房构图。以后据具体画面判断支撑是否有益。

## 历史 · v3 局修已退回

[原局修和实录](https://05199d7b46e48191818c23069d88f14c--3000--preview.chatgpt.site/field/)中，用户指出地刺仍然浮空。以下测试和独审记录仅属于旧版，不能证明新稿可玩。

从 `306f5619a` 恢复房源、按键和专项。相对该版，生产运行文件只有 `production/game/room_play/views/causeway.gd` 改动。中段两座刺台共用一块格栅的两端，顶端刺座接上方格栅。左侧两处交错的端点补短件。独审指出顶部宽台和刺柱之间的窄缝割裂了两块深色实体，复做时给台底和柱脚补了一道内嵌底梁，中间仅 10 × 6 像素的接片跨缝。支架在可站层后方，不能踩；三处支架和两处接头均无独立碰撞。没有新岩层。保留水平面、伤害范围、敌人、隐藏、奖励和镜头。

- 房源 `63180757e806`，画面 `086f24747ffc`。Godot 4.7.2 房内 61 项与接缝 139 项通过。d010 仅验本侧回退。统一宿主仍未接 P17。当前试玩用独立内存档，含 v4 当前房或缓存的槽不兼容，不改写旧档。
- 本次取物、直行、探井按 v3 同一组输入回放，直行 746 步，取物 1098 步，探井 817 步。三条轨迹逐字节一致。固定时刻全景按 RGB 逐像素核对，只有五处小范围和一道底梁发生变化。直行录屏止于转场。无声，未实测手机操控。
- 最终版另开独审，在取物 7.8、8.5、9.5 秒与侧支折角实机抽帧中未见新增假踏面或危险遮挡。全景中井底会被前景遮住，井下两帧能辨认横档。未连续审看井中段。详见归档中的 lastart/note.md。
- 通用房间检查仍报告 P09 的 runtime、recovery 记录不匹配。此前 P04 工作线已有同项问题，本轮未更新 P09 验收记录。
- 旧队列与其归档仍对应原版，不能用旧签名代签本版。M12.13 仍待用户审核。

[本版归档](braces.zip)使用独立目录，含页面、实录、轨迹、按键、复核记录和验证脚本。核对归档时选用未混入旧数据的副本。从仓库根目录执行，第一次解压仅用于提供 v3 对照。

```sh
unzip -n docs/project/worklines/plains_p04/crossing.zip 'build/p04-job/v3/*'
unzip -n docs/project/worklines/plains_p04/braces.zip
(cd build/p04-job/v3r && sha256sum --quiet -c SHA256SUMS)
python3 build/p04-job/v3r/verify.py build/p04-job/v3 build/p04-job/v3r
```

## 历史 · v4 退回

**P04 v4 动态灰盒未通过用户审核，暂停。** 送审归档保留历史记录。当前决定见[暂停回执](v4_hold.json)。[私有审核页](https://plains-p04-landing.zhipijun1996.chatgpt.site)已发布，可直达[取物实录](https://plains-p04-landing.zhipijun1996.chatgpt.site/#gear)、[整房图](https://plains-p04-landing.zhipijun1996.chatgpt.site/#overview)、[上层对照](https://plains-p04-landing.zhipijun1996.chatgpt.site/#upper)和[路线](https://plains-p04-landing.zhipijun1996.chatgpt.site/#route)。云端预览中继超时，未验证手机真机。队列停在 P04，未批准制作正式美术或换房。

用户初次要求

> 继续开发关卡灰盒，开始p04的设计，玩家已经经历了教学，下方隐藏入口，关卡横向挑战，主要引入地刺限制玩家落脚点

用户看过 v1 后要求局部修改，原版记录为 `hold`。

> 上方空间没有利用好，我期望齿轮需要经过更难的地刺登高挑战。还可以放一些远程怪物进一步压缩走位

用户看过 v2 后指出左上空置、怪物站位不合适，要求先推敲人物移动路线，再重做整个上半区，保留作者的创作空间。反馈原文见 `build/p04-job/v3/user.json`，对应 v2 的 `hold`。

用户看过 v3 后指出空中地刺与平台彼此割裂，要求保留成熟玩法，重做上半区构图并检验跟随镜头下的连续体验。原话见 `build/p04-job/v4/user.json`，对应 v3 的 `hold`。

本轮只做 P04 动态灰盒。P04 正式美术、P11 改动和默认战役替换均未获授权。M12.8 已通过。[M12.13](../plains_m12/production.md) 的七房统一入口、两处接缝与五房《晨潮》美术仍待用户审核。

## 接续

用户看过 P04 v4 后的原话

> v4比v3还要糟糕太多了！这种不规则岩层很丑。以后都不要用。为什么会退步这么大

**长期项目偏好。** 今后不再使用 v4 这类不规则岩层，尤其是用厚重弧腹、卷尾尖角或扭曲岩块串起落脚点的造型。其他曲线和自然岩壁不在此限。选稿与造型复核时按此把关，匿名首稿和首遇材料不附旧图或用户批评。

- 在仓库根目录运行 `python3 tools/m9/journey.py status` 和 `python3 tools/m9/journey.py room P04` 核对进度。已批准的 M9.1 区域规划保留原版。首稿只发匿名材料。
- [单房队列](../../room_queue.md)保留原下路体验单稿，`count=1` 对应这份历史委托。v3 的上层路线方案和 v4 的构图方案分别在 `v3/routes/`、`v4/routes/`，编号各自独立。
- 首访从 P03 经 d003 进入，向左经 d004 到 P05。用基础动作验证横向过刺、落脚选择及失误恢复。收藏与下方入口可独立发现。d010 靠近揭示，未制作的 P17 留待双向接通后补验。
- 按[灰盒验收](../../grey_gate.md)核对同版动态证据、独立首遇与各项独审、两侧实际过缝及美术可实现性。当时暂停，后续按页首的 v3 局修授权执行。

## v4 折翼与带齿长跨

基线 `306f5619a`，[房源](../../../../production/rooms/play/P04.json)摘要前缀 `a695ac4fd8`，视图 `22f4f5aa86`。构建指纹 `9818628e80eef1b8fcfb9f7c7f1dd6e92f4f723eb60aac9c6474bed98895ab08`，见 `v4/final.json`（`stage=await_user`、`user=pending`）。证据路径相对 `build/p04-job/`。

**选 02 的理由。** 01 把带刺的弧台一路排到顶，清掉飞敌后容易重复同一种跳法。02 从右侧短翼连升，登顶换成长距离助跑，最后隔缝再升领奖。主创把下两阶连成桥翼，在顶部留出真正可跌落的断口。长跨的反拱托住凹槽，收尾翼与西门弧檐间留出回落口。上层 13 段地刺沿实体边缘铺开，不再单独悬挂。见 `v4/direction.md`、`composition.md`、`layout.md`。以下坐标按实装与回放，已覆盖预案中的早期尺寸。

- **登高。** 右桥栅 y835 起步，沿两阶 y685、493 抵长跨右岸 y308。取消上层西向起攀浮栅，左来须穿桥下绕到右栅，回访路程更长。逆行和起攀已分段验证，未从左门连续跑完取物全程。下层西桥栅仍可接住从上阶失足的玩家。
- **换位与越槽。** 飞羽铃哨在 (1327,175)。`gear` 第 345 步首次预警时贴近画面左上，与 HUD 短暂重叠。第 384 步扇射。玩家从下方跑过，转身向右开枪，借反冲向左跨过 244 像素宽的槽。第 486 步落低岸 y367，铃哨仍有 4 血。第二轮出弹时铃哨已在右框外。停步样本 `press` 扣 1 心，`fire` 连射两枪清敌再拾齐 20 金。
- **末翼。** 先登 y244 的净阶，再跳上 y156 的实心领奖阶，站稳后按 W 或 ↑ 领取 (502,156) 的 TG01。向左走落，不能原地下穿。门前地面约在第 783 步入画，第 789 步着地，保留 5 心。左门高栅反抢的两次样本都未登上末翼，未穷举捷径。

[回放与按键](../../../../tools/room_play/p04/README.md)使用 Godot 4.7.2、60 Hz。独立试玩用 `godot --path production --script res://game/room_play/run.gd -- P04 right`，不读写原槽。隔离存档实测当前房或缓存含 v3 布局会拒载，文件保持原样。同版重载正常。

**验证范围。** 流程回归 81 项、房内专项 122 项通过。旧西门门楣测试起点落入新弧墙，正式脚本已修正起点并保留原断言，重跑接缝 139 项通过（`v4/qa/seams.log`），西门补测 65 项通过。10 组下路和门段回放共 3893 步，玩家位置和镜头与 v3 一致，飞敌坐标改变。d010 只验本侧退回，P17 未接。详见 `v4/qa/process.log`、`core/`、`seams/`、`walk/`。

**终审保留三项观察，见 `v4/director.json`。**

1. 首次预警时翅尖出框，血条短暂遮住敌身。约第 356 步脱离遮挡，距放弹约 0.47 秒。
2. 领取演出中大小齿轮同时出现，首次观看可能误以为还能再领。实际只入账一件 TG01。
3. 离开领奖阶前看不见旧栅，落地前约 0.1 秒才看见地面。持续向左和松手两个样本都落在宽阔无刺的实地。

### v4 恢复

归档恢复已实测。在同版代码的干净副本中，从仓库根目录按顺序解压。先恢复 v4，再补 v3 与更早证据。`-n` 防止旧文件覆盖新版队列。

```sh
unzip -n docs/project/worklines/plains_p04/wings.zip
unzip -n docs/project/worklines/plains_p04/crossing.zip
unzip -n docs/project/worklines/plains_p04/upper.zip
sha256sum --quiet -c build/p04-job/v4/seams/sources.sha256
python3 tools/work_grey_gate.py build/p04-job/group user docs/project/worklines/plains_p04/v4_hold.json
python3 tools/work_room_queue.py build/p04-job/queue status
python3 tools/work_spatial.py build/p04-job/group status
python3 tools/work_grey_gate.py build/p04-job/group status
```

整房图为 `v4/panorama.png`。同目录 `gear.mp4` 走取物全程，`press.mp4` 和 `fire.mp4` 从 t290 起对比停步与反击，`main.mp4` 走下路。原速无声，时码见 `v4/capture/README.md`，操作与视图边界见 `v4/probes.md` 和 `v4/view.md`。

## v3 历史记录 · 从桥翼登高到左龛

基线 `009725e7c`，[房源](../../../../production/rooms/play/P04.json)摘要前缀 `63180757e8`，视图 `bcdfb94292`。构建指纹 `60963ba75952afea63127518f7c3de37599ef49c7ff019d622446836050f80bd`，见 `v3/final.json`（`stage=await_user`、`user=pending`）。以下证据路径相对 `build/p04-job/`。

**为什么选 01。** v2 把攀登和领奖收在桥上方，左上方缺少让人继续走的目标。两位作者先各自勾出[移动路线骨架](../../../bible/room_authoring.md)，再推敲台面和敌位。单房总监选了 `v3/routes/01.md`。玩家从两翼起攀，在桥心折返越刺，先从飞敌下方抢过，再回身开枪借反冲向西跨刺。即使先清敌，左上仍要越拱顶、向下收脚、再挑高领物。详见 `v3/direction.md`。作者可以调整路线、留白、落点和射角，图上的点位只供推演。

**从图到实走。** 下层保留六段刺，上层增加七段。桥翼脚面 y835，经桥心 y595、东台 y428、登顶台 y254 到窄脚 y302。越过飞敌后上拱顶 y164，俯冲收在 x592–698、y319 的低台，再到左龛。齿轮锚点 (152,185)，站稳后主动领取，下穿落回 y505 的门栅。左门栅直冲最高脚底约 y201，差约 16 像素。两次离沿斜冲没抢到低台，未穷举所有捷径。东脚竖冲可省桥心一折。失去低台时实测可落在下方宽地面。

- 飞羽铃哨 `wing` 固定在 (1390,156)，9 血，索敌 580，平飞弹程 462。普通视野宽 800。t453 画外起手，t460 被刺座遮挡取消，没有出弹。t521 再次预警时射手和落点同屏，0.65 秒后发出三枚扇形弹。留敌短跳能穿过，回身枪打偏也能越刺。多按 8 帧会撞敌。晚 50 帧起跳可能在 t592 中弹、t608 落刺，隔 16 帧扣两心，回右门。
- `species.d44f4f270319` 从单发改绑 `enemy.fan_sentry`，将来装配同物种也用飞羽行为。未查到其他已装配的同物种实例。无增益时掉四枚各 5 金，共 20 金，比 v2 多 15 金。拾取后才入账，击杀、TG01 和探井各自独立。核验见 `v3/system.md` 和 `v3/core/`。
- 10 组下路和门段回放共 3893 步，与 v2 同输入的位置、镜头和状态一致。房内专项 61 项、接缝 139 项。定位专项与连续输入分别留证。d010 仅验本侧回退，未验 P17 跨房。此前 P09 旧记录不符的问题不在本轮范围。
- 历史输入见 `v3/gear.keys`、`v3/press.keys`、`v3/fire.keys` 与 `v3/probes/`，使用 Godot 4.7.2、60 Hz。独立试玩运行 `godot --path production --script res://game/room_play/run.gd -- P04 right`。同版重载已验。按宿主校验，旧 m13 槽若当前或缓存含旧 P04 布局，会拒载且不迁移。未实际加载旧槽，保留原档即可。

### 终审保留的观察项

- 手机复核优先看停步观察后再跳是否频繁触发中弹后落刺。上述晚跳样本在约 0.27 秒内扣两心，击退后几乎来不及修正。若经常发生，重开这段打磨。
- t453 的画外预警虽被取消，仍会请求警示音。t675 另有一次画外追射，取物路线已在弹程外，回头时未验。录像无声，未实听预警。
- 首遇抽帧能看懂领奖结果，但没能确认按键。键鼠试玩时在左龛站稳后按 W 或 ↑ 主动领取，取物片尾仍在 P04。质量主审与专业独审使用游戏内按键回放，总监依据抽帧和 60 Hz 轨迹裁决。详见 `v3/director.json`。

### v3 单独恢复

在 v3 代码的干净副本中，从仓库根目录依次执行。先解 v3 包，再用 `upper.zip` 补齐 v1、v2 历史证据。`-n` 保留先解出的本版队列与封存记录。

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
