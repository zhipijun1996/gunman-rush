# M7 实录与整房采集

从仓库根使用已装配且本轮锁定的 build/m7/lab，先确认同版走线已跑通。需要 Python 3、Pillow、ffmpeg、ffprobe、项目定制 Godot 和 Xvfb（自动查找 PATH 或 /tmp/x46/usr/bin/Xvfb，可用 XVFB 指定）。每次使用新批号。/dev/shm 为临时存储，重启前归档。

```bash
batch=take01
export M7_LAB="$PWD/build/m7/lab" M7_SIZE=960x540 M7_BASE=0
bash tools/m7/film/capture.sh "$batch" atlas
bash tools/m7/film/capture.sh "$batch" main
d=/dev/shm/m7film/$batch
cmp "$d"/{atlas,main}/version
(cd "$d/atlas" && test "$(cat status)" = 0 && sha256sum -c atlas.sha256)
(cd "$d/main" && test "$(cat status)" = 0 && sha256sum -c source.sha256 && sha256sum -c delivery.sha256)
```

- atlas/ 下 P08、P12、P11、P10、P06、P07 各一张 PNG。独立诊断存档由 m7/entry.gd 取得初始枪后定向入房，暂停后按实际房界使用独立全景镜头并隐藏正层 HUD。P06 沿用 M5 的 MorningTide 全景调用。全景与实际连续实录分开取证。
- main/ 下 original.mp4 为实时渲染逐帧管道编码的原件，无声。media/run.mp4 为手机交付片，H.264 YUV420p、960×540、30fps、MP4 faststart。全片不切不变速，原件不超过 23 MiB 时逐字节复制，超限时双遍转码，仍超限则失败。仅做桌面编解码检查，未验真机或声音。
- 主路径只读取一次 tests/fixtures/pr175/P08.json，起点 d007，已通过 P07、有枪，无 W，未触发 town_arrival。使用 walk/run.sh 拼接的触屏脚本，无人工操作。使用默认跟随镜头与正常 HUD，60 Hz 物理步、30 Hz 固定绘制，frame_post_draw 每帧经管道送 FFmpeg。处理速度与播放速度分开，模拟帧内不按墙钟跳帧。
- timing.json 记录每个提示的近似时点、首尾引擎帧号、持续秒数、对应帧及两版摘要。输入与可见响应可能相差一帧。trace.csv 记录触控、房间、位置与生命等，log 记录进出房和结束状态。anon/01.jpg、02.jpg、03.jpg 顺序涵盖前中后段，各 3×3，逐行从左到右，27 张样本包括首尾帧，不叠字。盲审只转交匿名副本。录屏不判断体验结论。
- 以 status=0、runner.status=0、commands.log 中 COMPLETE、log 中 ATLAS COMPLETE 或 M7 PASS main 为完成标志。before.sha256 和 after.sha256 校验运行前后的装配工程、路线与采集脚本。identity.json、ffmpeg.txt、replay、commands.log、review.log 保留引擎与命令。失败保留原目录并改批号。若仅后处理失败且原件仍有效，先另存部分产物，复核 source.sha256 后以 python3 tools/m7/film/review.py "$d/main" 重转。

### 交付版

本次用 `--lab lab4` 和 `M7_LAB="$PWD/build/m7/lab4"`，批号 `take04`。录制的主路触控驱动和每步轨迹与无画面主路复跑逐字节相同。2634 帧、87.8 秒。[12 个时码](cues.json)对应本片，后续修订按新片校正。交付片与管道编码原片摘要相同，图为六张全景按世界坐标合成的 8400 × 5050 PNG。[摘要](runs.json)涵盖送审页、影片、整图和中文任务书。

模拟页面操作检查包括逐房查看、时码跳转及任务书复制和下载。托管预览中继未能开放浏览器端口，未核实真实浏览器布局、手机播放和系统下载应用的编码选择。

附片由[独立操作复核](replay.md)的 direct 驱动录制。仍从同一西口出发，查塔后直接下井，从北口回到西驿。928 帧，约 30.93 秒。与自动复跑相比，录制最后多等待一个无输入物理步，驱动与终存档一致。主片、附片是两次独立运行。

```sh
export M7_LAB="$PWD/build/m7/lab4"
bash tools/m7/probes/film_direct.sh extra4
d=/dev/shm/m7film/take04
python3 tools/m7/delivery/build.py --atlas "$d/atlas" --film "$d/main/media/run.mp4" \
  --cues docs/project/worklines/plains_m7/cues.json --version 'M7 · c6f453cf' \
  --extra /dev/shm/m7film/extra4/direct/media/run.mp4 --extra-title '查塔后直接回镇' \
  --output /dev/shm/m7phone4plus
node tools/m7/delivery/phone.mjs /dev/shm/m7phone4plus
node tools/m69/test/phone.mjs /dev/shm/m7phone4plus/dist
```
