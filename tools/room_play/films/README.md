# P06、P07 原速对照

在带有本目录和对应 production 源码的仓库根目录执行。环境为 Linux，Godot 4.7.2，X11，Mesa OpenGL 3，Python 3.11+，Pillow，FFmpeg 7.1 和 ffprobe。需已导入工程。无桌面时可用 `xvfb-run -a -s "-screen 0 1280x720x24" bash` 开终端。

```bash
set -euo pipefail
umask 077
export R="$(mktemp -d)"
export PYTHONDONTWRITEBYTECODE=1 GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
mkdir "$R"/{film,media}
echo "$R"
F=tools/room_play/films
python3 "$F/record.py" "$R/film/six" p06
python3 "$F/record.py" "$R/film/seven" p07
python3 "$F/check.py" "$R/film/six" p06 "$R/media"
python3 "$F/check.py" "$R/film/seven" p07 "$R/media"
```

每条从指定门口独立起步，使用 WorldGameHost 的房内存储，初始枪、5 点生命，无战役来档。JSON 的 keys 按 60 Hz 物理刻度给键鼠路由送移动、跳跃、射击。P06 改编自 tools/m55/nest.json，低路经过甲虫时采用 production/tests/plains_p06.gd 的等候与下射。P07 改编自 experiments/arena7/show.json，按固定方向与间隔开枪。均用实际游戏镜头和 HUD。没有覆盖手操、手机、战役连续过门、设备性能或声音。

每房各进程单独渲染 toggle、formal、geometry。toggle 从正式场景开始，按下表时刻走切换视图入口。录像内不重开、不换机位、不拼接。预跑全程执行输入和物理，只对选段内偶数刻度取图。JPEG 文件名的数字乘二为从进房起算的刻度。首帧从 0 秒播放。输出 960×540、30 fps、H.264、无音轨。

|房间|入口|刻度区间|帧数|时长|片内切换时间|
|---|---|---|---:|---:|---|
|P06|d005|[1200, 2160)|480|16 秒|2、5、8、11 秒|
|P07|d006|[120, 1020)|450|15 秒|3、6、9、12 秒|

保留 film 各房的 version.json、source.json、complete.json、check.json，以及各条的 raw、keys、trace、command、godot.log、exit、hashes。source.json 锁定本入口脚本、舞台、输入和生产房依赖，排除独立的开场房源、呈现代码与导入缓存。录制前后核对来源。检查脚本逐刻度对照三条记录中除 view 外的所有字段，并将切换片每帧低分辨率 RGB 样本与两条独立实录比对，逐帧检查转码时间戳与 PSNR。check.json 含实际事件时间、FFmpeg 命令、原件清单摘要、输出摘要和检查结果。失败保留原目录，换版重录请另选空目录。若仅转码失败且原件、来源仍一致，保留旧输出，在另一空媒体目录单独重跑该房 check.py。
