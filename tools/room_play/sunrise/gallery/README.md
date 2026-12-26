# 晨潮手机阅览包

同一份模板组装单间、选集或完整 22 房。先列本轮 10 间，再列复看 12 间。整图可双指放大、拖动和左右换房。点影片后才加载原速实录，播放器外保留原片直开与下载。网页不需要外部资源。

## 从封存批次选片

在项目根目录运行。设置 `BATCH` 为已封存的 journey 批次目录，`WORK` 为采集和站点以外的工作目录。工具需 Python 3.11 以上、带 WebP 的 Pillow 和 ffprobe。手机测试另需 Playwright 与 Chromium。输出使用新路径。

```sh
gallery=tools/room_play/sunrise/gallery
batch="${BATCH:?}"
work="${WORK:?}"
plan="$work/selection.json"
site="$work/album"
python3 -B "$gallery/plan.py" "$batch" "$plan" --frames 5 --candidates "$work/candidates.json"
```

工具按批次 `plan.json` 的 key 读取实际报告。核对批次与每条路线的 DONE、摘要、版本锁、录制轨迹和回执。首轮按每房 4、5 或 6 帧分配，优先保留补片中的一帧。可用数量不足时只取现有画面。请按 `candidates.json` 复看后编辑 `selection.json`，保留其中的 `source` 和 `batch`。

- `takes` 依次列主片和补片。每项 `dir` 相对选片文件，`rooms` 只列希望开放的房号。可仅列 P12，跨区后返回仍会生成复访入口。
- `maps`、`samples` 写整图和跟随帧的 60 Hz 物理步号，`clips` 写片段的 `from_tick`。省略时全取，空数组排除。可再用 `visits` 按轨迹中的房间起始步筛选入口。同一条 MP4 只存一次，跨房后仍播放完整原片。
- `caption` 最多 18 字。唯一一条 `feature` 为真的影片用 1 到 6 字短名，在页首可直接点播。默认选用 counter 的“守岸”。若去掉此片，请一并去掉该标记。
- 只做单间时，选片可加 `--only q11,counter --frames 6 --preview`，估算和组装也加 `--preview`。早期仅有单条封存的目录另传 `--master "$gallery/../journey.json"`。预览至少要有整图。全区要求每房同时有整图、跟随帧、实录。

## 估算、组装与复核

```sh
photos=original
python3 -B "$gallery/folio.py" "$plan" "$site" --photos "$photos" --budget-mib 480 --size
python3 -B "$gallery/folio.py" "$plan" "$site" --photos "$photos" --budget-mib 480
python3 -B "$gallery/folio.py" --check "$site"
python3 -B "$gallery/compare.py" "$plan" "$site" "$work/evidence"
python3 -B "$gallery/smoke.py" "$site" --screens "$work/screens" --offline-room P11
```

`--size` 只读，实际编码后统计。查看 `mp4_bytes`、`map_bytes`、`sample_bytes` 和逻辑总量 `bytes`。`allocated_estimate` 按目标盘逐文件向上取整到存储块，不含目录元数据。`fits` 同时考虑可用空间和预算。预算超额或可用空间不足时组装中止。建议在目标盘留出余量。写入同盘临时目录，复验后改名，最终只有一份普通文件。

| 照片选项 | 保存内容 |
| --- | --- |
| original | 原 PNG 和 JPEG，默认 |
| lossless | 整图可改用逐像素核对的无损 WebP，跟随帧保留原件 |
| hq | 整图和跟随帧可改用同尺寸有损 WebP，默认品质 95，`--quality` 可选 90 到 100 |

只在副本更小时更换，始终保留实拍尺寸和原片字节。页面分别标注原图、无损图或高清图。房间目录、整房预览、跟随帧预览分别限长边 256、1200、780 像素。P22 按采集的单屏整图显示。

`compare.py` 输出尺寸、亮度和 RGB PSNR、主角局部、296 和 360 像素宽对照图。左为采集图，右为交付图。可传 `--regions` 指定额外的危险物等取样区，格式如 `{"P04-room-01":[[120,80,300,200]]}`，数值是原图左上角坐标和宽高。压缩后仍需目视复核。

`smoke.py` 仅开本机临时 HTTP 服务，检查轻首屏、缩放、换房、原片定位、断线重试、无脚本浏览和可选的单房离线包。追加 `--relocate` 会临时复制一份普通文件到带中文和空格的多级目录，需要相应临时空间。该测试模拟手机尺寸，不覆盖真机 Safari。

只交付通过核验的 `album/` 内容，入口为 `index.html`，可加房号片段如 `#P11`。不要带上采集目录、选片单、证据图或测试截图。页面在不支持 Range 的静态服务上点击后加载完整原片，最近一条可跨房复用。iOS 如果阻止自动起播，可再点播放器播放键。

## 在接收端离线保存

用同版本的 gallery 源码和 Python 标准库即可。将 `SOURCE` 设为可访问的站点目录地址或本地目录，`CHECKS` 设为组装回执的 `checks` 值，均在接收端设置。版本固定可避免下载期间混版。

```sh
python3 -B "$gallery/save.py" "$SOURCE" P11.zip --room P11 --checks "$CHECKS" --size
python3 -B "$gallery/save.py" "$SOURCE" P11.zip --room P11 --checks "$CHECKS"
python3 -B "$gallery/save.py" "$SOURCE" album.zip --checks "$CHECKS"
```

可重复传 `--room`，省略则保存全部。估算只读取清单。实际保存逐文件校验并直接写入本地 ZIP，无需在服务端另存归档。单房包带完整关联原片。解压后打开 `index.html`。若浏览器限制本地文件，可在解压目录执行下列命令，在同一设备访问 `http://127.0.0.1:8080/`。

```sh
python3 -B -m http.server 8080 --bind 127.0.0.1
```

## 维护位置

房名、整房边界和入口对应关系在 `rooms.json`，分组顺序在 `takes.py`。补片映射与选帧在 `plan.py`。页面结构、样式和交互分别在 `page.py`、`folio.css`、`folio.js`。线上与离线通过 `bundle.py` 共用同一模板。改动后需重新组装并核验。
