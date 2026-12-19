# M56-CAP-2 实录技术回执

- 锁版 66a2cfe5e19ef9fd675065277e4c4df72e71818b。production 和 tools/m5/rescue.json 共 3636 项，采前、采后与 Git 提交一致。详细命令和参数见两目录下 replay、commands.log、identity.json、verified.txt 与 beetle/render/commands.log。主清单为 beetle/render/review.json。采集、整房、验源、转码退出码均为 0。take1 因甲虫表现脚本更新停止，未使用。
- Linux Xvfb :187 与软件渲染，调用真实 Godot 触屏事件的自动脚本，非手机手操。入场存档见 beetle/observed.json，使用 observe.sh 于 M5 START 捕获。P06 南口，初始枪，无装备，全程 5 HP。整房单独开局，atlas/atlas.png 是专用全景镜头，未插入影片。
- AVI 共 485 帧，前 130 帧为入口加载且关闭绘制。第 130 至 484 帧有 DRAW 记录，因此 Godot 的渲染汇总为 355 帧。实际以 ffprobe 和逐帧时间戳为准。V-Sync 驱动警告及空间预警见日志，未发现截断或跳帧。原片软链 beetle/movie.avi 的目标位于 /dev/shm。归档需要保留实际文件。
- 选取原片零基帧 [179,479)，即 [5.966667,15.966667) 秒。无段内剪切，保留原声，10 秒 300 帧。依据事件回调帧，成片 3.633 秒格挡、4.033 缩壳、4.433 再挡、4.967 探头、5.233 出壳、5.700 留空壳。6.400 秒站稳空壳，7.700 秒落在上岸平台。无受伤、死亡、房间切换或重试。
- 首尾及 14 个中间帧已解码比对，RGB 平均绝对差各小于 3/255。原片与成片 48 kHz 音频单声道混合样本相关系数 0.998396。正式交付只有 MP4、首帧海报及独立的匿名顺序图。check-*.jpg 为内部核对缩略图，不交盲审。
- 项目根目录按 tools/m56/capture.md 使用新批号复现。核验本次文件运行 sha256sum --check build/m56/capture/take2/archive.sha256。
