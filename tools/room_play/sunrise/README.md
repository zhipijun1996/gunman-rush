# 平原实机采集与复验

从仓库或锁版快照的根目录运行。需要已导入的 `production`、Godot 4.7.2、Linux X11、Mesa llvmpipe、Python 3.11 以上、Pillow、FFmpeg 7 和 ffprobe。FFmpeg 需含 libx264 和 PSNR。无桌面时可先用 `xvfb-run -a -s "-screen 0 1280x720x24" bash` 开终端，在下列采集命令末尾加 `--display "$DISPLAY"`。默认显示器为 `:459`。

每条命令使用新目录和隔离存档。正式物理控制器以 60 Hz 处理按键，游戏相机、HUD 和房间交接由原有宿主管理。以第 0 步为起点，每两步记录一帧，输出 1280×720、30 fps、H.264、CRF 17、无音轨。暂停、转场、失误和空段随回放一起保留。录制区间包含奇数个物理步时，最后一个偶数步仍显示一整帧，片长比输入多 1/60 秒。脚本仅验证这些桌面回放，未验证声音、手操或手机性能。

## 一次录好单房预览

输出根由 `SUNRISE_ROOT` 指定，默认 `/dev/shm/dawn22`。每个输出根共用一把 `camera.lock`。下面示例使用可留存路径。临时内存盘重启后会清空。请给长片预留足够空间，转码检查完之前会保留原始 JPEG 序列。

```bash
export SUNRISE_ROOT="$HOME/plains-capture"
camera=tools/room_play/sunrise/film.py
python3 -B "$camera" preview P04 left p04/directup.keys \
    --route P04 --maps P04:61 --samples 0,20,62,122 --clip 0:124
python3 -B "$camera" --verify preview
```

若预览只关心一段动作，选一个 120 至 240 步的区间，一次给定 `--clip`、`--maps` 和 `--samples`。例如 `--clip 420:600 --maps P04:509 --samples 420,510,598` 在足够长的 P04 回放里录 3 秒。把地图放在片内未取镜头的奇数步能避免额外重跑。所有命令均从真实入口走完整条按键轨迹，选段以外跳过不需要的绘制。短片与长片保持相同采样率、分辨率和压缩质量。已经录完的原片可在 `live/frames/` 按物理步检索，复制现成样帧即可，无需重复录制。

## 常用命令

```bash
# 完整原速录像和两张整图
python3 -B "$camera" through P10 d012 crest/ascent-retreat.keys H \
    --route P10,P22,P10 --maps P10,P22
# 沿同一输入在多个时刻只拍地图
python3 -B "$camera" maps P10 d012 crest/ascent-retreat.keys H \
    --maps P10:566,P22:1200,P22:1390 --stills --samples none
# 只取指定游戏相机原帧
python3 -B "$camera" picks P04 left p04/directup.keys \
    --stills --samples 0,20,62,122
# 两次过门独立成片，保留两段之间的完整物理记录
python3 -B "$camera" seams P10 d012 crest/ascent-retreat.keys H \
    --clip 1000:1240 --clip 1350: --size 960x540 --release
# 原生房与含菜单触控的输入
python3 -B "$camera" bells P06 d005 films/p06.json --maps P06 --clip 1200:2160
python3 -B "$camera" town P08 d007 p08/first.keys --touch --maps P08,P12
# 显式使用景观节点提供的整图重绘接口
python3 -B "$camera" tower P12 right p12/fault.keys W D --route P12 \
    --maps P12:143 --atlas P12 --samples 110,126,144,180 --clip 110:182
```

| 参数 | 用法 |
| --- | --- |
| 输出、起房、入口、按键 | 按此顺序给出。输出可为根下的相对名或绝对路径，目录必须尚未存在。按键可用当前目录路径或相对 `tools/room_play` 的路径。`films/p06.json` 和 `films/p07.json` 取其 keys 字段，沿用默认美术。 |
| 起始标记 | 可在按键后给 `W D H Q` 等原有选项。宿主仍检查来向和通行条件。`--route` 指定预期房序。仅对预期拒绝的回放可用 `--allow-error` 明列 trace 代码。引擎报错始终停止。 |
| `--touch` | 使用项目既有 `p08/capture.gd` 处理菜单触控。含 @ 指令或带存档时自动使用。`--save` 指定原生存档，槽名从档内读取，`--slot` 可二次核对。不与起始标记混用。 |
| `--clip A:B` | 以物理步计，包含 A，排除 B。A 为偶数，省略 B 录到结束。可按时间顺序多次给出，不重叠，每段独立成片。省略该参数录全程。 |
| `--stills` | 不录片，只拍指定的地图和相机帧。每次换房会预热原生景观缓存。 |
| `--samples` | 逗号分隔任意物理步，允许奇数。默认每个片内房间三帧和每段首尾，纯图模式在全程内选样。`none` 关闭。 |
| `--maps` | 可用房号、`房号:步号`、纯步号，逗号分隔。`all` 对实际到达的每个房间各取一图。自动时刻优先选择最长的稳定停留段。指定时刻必须在目标房内且不处于转场。 |
| `--long-edge` | 整图长边，默认 4000 像素。短边按真实矩形等比取整。 |
| `--release` | 完成原件摘要、逐帧解码对照和来源复验后才清理 JPEG 中间序列。样帧、整图、影片和每帧原始摘要保留。需要留存全部原帧时省略。 |

## 整房边界与可选景观接口

额外视口与实际会话共享 World2D，以切房提交后 `active_document.bounds` 给出的左上角、宽、高取景，平移负原点后缩放。HUD 位于游戏视口，整图中不含 HUD。P22 使用 `[0,1250,800,450]`，只取 800×450 单屏可用区，默认导出 4000×2250。世界原点到本房上沿之间的 1250 单位空白不计入图片。P21 同样保留文档给出的偏移。

内置全景取景会临时改远景的可见范围和视差。停帧时下一张跟拍可能继承这个范围，哪怕两张图用的是不同步号。只要同一条任务还有任意跟拍帧，采集器便以相同按键单独重放内置全景，并再次逐字节核对轨迹。仅拍地图时仍只走一遍有画面的重放。

P16、P17、P20 的远景在 `TreasureView/Finished` 下。取整图时由采集器按实际房界重绘远坡和空气层，避免用小视口的裁剪边界切断画面。可用 `--stills` 复查 `q16 q17 well`。同时比对 P19 整图和三条路线的跟拍帧，正常相机应保持原样。

新增房间若有 `active.room/PlayScenery` 节点，可让该 Node2D 提供 `_update_layers(view: Rect2)`，仅按范围刷新当前景观。使用 `--atlas Pxx,Pyy` 显式指定已实现此方法的地图目标。重绘接口须可在同一物理步重复调用，不得更新玩法、动画时钟或相机。录制器传入实际房间边界，取图后传回原视野，不移动镜头或缩放游戏窗口。缺失方法或房号不匹配会停止。未实现该方法的旧房沿用默认方式。

## 核验与交接

默认对生产源码、游戏资源、导入资源、按键、来档和采集器做前后 SHA-256 校验。也可通过 `--source` 提供从仓库根执行 `sha256sum -c` 的锁版清单，此时生产内容以指定清单覆盖范围为准。无 Git 的快照以清单摘要作为版本。脚本可从另一个路径以绝对路径启动，按键、工程和清单条目相对于当前工作目录。每次换版或采集失败后保留旧现场，改用新目录重录。

```bash
python3 -B "$camera" --verify through
(cd "$SUNRISE_ROOT/through" && sha256sum -c DONE && sha256sum --quiet -c checks.sha256)
```

采集时运行独立无头基线，逐步对照轨迹，逐帧核对 MP4 时间戳和解码 PSNR。离线 `--verify` 读取封存目录，复查产物摘要、轨迹字节、原帧清单、地图与样帧归属以及每帧时间戳。原始 JPEG 已释放时，只能核对保留帧和全序列摘要。离线复验不启动项目，也不验证当前工作树。

成片为 `run.mp4` 或 `run-01.mp4` 等，整图为 `p04.png` 等，同房后续图片加步号。样帧在 `samples/`，文件名为物理步。`report.json` 记录版本、参数、时码、片段、图像边界、完成状态与摘要。`events.json` 记录过房、生命值变化等时刻。命令、返回码及各次运行日志保留在采集目录。盲看时另行复制指定媒体，并改成中性文件名，不随附输入、走法、角色说明、作者、脚本或日志。

## 22 房批量入口

`journey.json` 按实测次序列出 26 条独立回放、22 个整图时刻和 397 个指定跟随帧。各条从自己的来向起步，共 43,889 个物理步。切房保留实际来回路径，未把不同起点的路线拼成一局。清单记录采集范围，不表示所有房间均已通过美术验收。

按两个相邻房间之间的同一开口计，录像覆盖 23 个区内开口，其中 13 个拍到了两个方向。补片 `ridge07` 从 P06 走到 P07，打完两波并结算后进镇。录像保留两处过门，物理记录包含整场。补片 `back21` 从 P21 的试玩入口返回 P08 再进房，只展示 d400 已解锁的往返。剧情门的两个条件由该试玩入口提供。P12 经过钟心塔前厅 Z01，前厅不计入平原房数。

先在已导入的目标版本根目录检查输入。下列命令中的批次名都指向 `SUNRISE_ROOT` 下的新目录。复拍旧版时可用 `--revision` 指定至少 7 位的 Git 提交前缀。

```bash
export SUNRISE_ROOT="$HOME/plains-capture"
j=tools/room_play/sunrise/journey.py
python3 -B "$j" --check
python3 -B "$j" --check through q11
python3 -B "$j" counter-frames counter --stills
python3 -B "$j" preview q04 --clip 420:600
python3 -B "$j" atlas --maps-only
python3 -B "$j" select q04 q11 counter
python3 -B "$j" region
```

- `--check` 只校验已入库按键摘要、总步数、房序、地图与切房区间、样帧和片段范围，不启动 Godot。未给路线名时选中全表。指定多条时仍按清单顺序执行。
- `--stills` 只取整图与指定相机帧。 `--maps-only` 仅执行有地图的路线，默认 16 条产生 22 张图。单条 `--clip A:B` 可重复使用，覆盖该路线原先的选段，只保留区间内的地图和样帧。三种模式互斥。任何选段均从原始起点执行完整物理输入。
- 批量模式默认在逐帧复核后清理非样帧 JPEG，保留 H.264 影片、整房 PNG、指定原帧和逐帧摘要。加 `--keep-raw` 留存全部原始 JPEG，需要较大磁盘空间。
- 若录制中断，用 `python3 -B "$j" region-retry --retry-from region` 在同一输出根另建一批。重试时沿用原命令的路线、选段及采集选项。已写出路线回执的条目须通过完整复验，随后用同盘硬链接复用文件。缺失回执的条目重新录制。旧目录保留原样，两批共享原件，不要原地编辑。来源锁、计划或存档条件不符时终止，换版应另起批次。

### 改选整房重绘接口

`--plan 路径` 可替换默认整张路线表。按键路径相对于 `tools/room_play`。 `route` 包含重复到访，`starts` 为每次到达的首步，`crossings` 为转场半开区间。 `samples` 和 `maps` 使用同一原始物理时轴。 `gameplay` 为去除显示模式字段后全部轨迹的规范 JSON 摘要。换按键、路径或物理条件时，需先取得新的独立基线。

仅当目标房已提供前述重绘方法时，才在该条记录中显式设置 `atlas`。可用房号字符串、逗号串或房号数组，必须是该条 `maps` 的子集。当前清单的 `q11` 使用 `"atlas": "P11"`。同一条跨房路线可以只为其中一个目标启用，未声明的房间沿用原有方式。切片若移除了该地图，也会移除对应的 `--atlas`。无此方法时实录失败，不能默默替换镜头。

### 封存与复核

从未修改的生产工程运行。首尾各读一次生产源码、资源、导入缓存、按键和工具的全量摘要。每条回放前后还检查当前提交、文件集合、设备、inode、大小和纳秒修改时间与状态变更时间。各片的 `source_lock_sha256` 绑定同一份完整清单。运行中请勿重导入或改动工程。使用快照时保留完整清单和原始输入。输出根的 `.sunrise` 存放按内容寻址的来源清单，便于连续复录时校验同一版本。

批次内的 `plan.json` 为本次实际选择，可传给手机页工具的 `--plan`。各路线影片、地图、原帧和标准报告存于对应 `key/`，`key.check.json` 记录报告摘要、完整房序与基线对照。只有批次根的 `DONE` 写出后才算整批完成。下面从已封存结果重查批次和单条记录。

```bash
(cd "$SUNRISE_ROOT/region" && sha256sum -c DONE && sha256sum --quiet -c checks.sha256)
python3 -B tools/room_play/sunrise/film.py --verify region/counter
```

### 手机交付的编码选择

单条和批次都可传 `--preset slow --crf 18`。仍以 1280×720、原速、30 帧、逐帧校验输出。默认保留 `veryfast` 和 17。批量设置写入主回执与每条影片报告，续跑须保持相同参数。不同房间的实际容量取决于画面与运动，成包前用[手机页工具](gallery/README.md)按实际影片复算。

## 全区原速精选

审核画面时可用 [highlights.py](highlights.py) 缩短影片。此模式保留全部 26 路的 43,889 步状态验证、397 张同刻抽样与 22 张整房图。每间都有一段连续的实机镜头，23 个区内连接均至少拍到一次。各条录像是独立选段，片外跟拍可从同局按步号定位。若要整条长片，仍按上节的完整计划运行。

从仓库根目录运行。先设定有空间的输出路径，再生成新计划。计划文件与批次目录必须用新名称。

```bash
export SUNRISE_ROOT="$HOME/plains-capture"
mkdir -p "$SUNRISE_ROOT"
sun=tools/room_play/sunrise
plan="$SUNRISE_ROOT/region-highlights.json"
rev=$(git rev-parse HEAD)
python3 -B "$sun/highlights.py" "$plan"
python3 -B "$sun/journey.py" --check --plan "$plan" --revision "$rev"
python3 -B "$sun/journey.py" region-shots --plan "$plan" --revision "$rev" --preset slow --crf 18
```

生成器只改 `journey.json` 各项的 `clips`，每个区间按 60 Hz 原始物理步左闭右开，偶步起，单独输出一段原速影片。保留完整按键、所有来向、旗标、起点、物理步数、过门、状态摘要、397 张原样帧及 22 张原整图。避免命令行 `--clip`，它会筛掉区间外的图。生成器核对选段不越过原录范围、完整包含所拍转场、每间主房至少连续 3 秒及所有内部接边。影片内容与像素质量仍由正式实录和复验确认。

保持生成的计划原路径与内容，保留批次的 source.lock、source.sha256、plan.json、checks.sha256、DONE 和逐路证据。若失败且版本、输入、参数和锁均未变，使用同一条正式采集命令，改批次名并追加 `--retry-from region-shots`。重试到新目录。更换来源时重新锁版和采集。
