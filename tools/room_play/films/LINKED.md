# P05、P06、P07 同一局往返录制

在已导入 production 的仓库根目录使用 Linux、X11、Mesa llvmpipe、Godot 4.7.2、Python 3.11+、Pillow、FFmpeg 7.1 和 ffprobe。无显示器时可先开 `xvfb-run -a -s "-screen 0 1280x720x24" bash`。

```bash
set -euo pipefail
umask 077
export PYTHONDONTWRITEBYTECODE=1 GODOT_SILENCE_ROOT_WARNING=1
R="$(mktemp -d)"
echo "$R"
F=tools/room_play/films
python3 "$F/linked.py" "$R/main"
python3 "$F/linked_check.py" "$R/main" "$R/media"
python3 "$F/linked_mobile.py" "$R/main" "$R/media"
```

从 P05 东侧 d004 以新建独立存档进入，初始枪、5 点生命、0 金币。脚本使用正式 stage/host.gd、原镜头和 HUD，向视口发送触控事件并模拟 F6 按键，按游戏入口相同的按下沿调用 Stage.select。进入 P06 取箱，走下路进 P07 两波战斗，到东台领取奖励后返回 P06、P05。跨门完全由角色移动触发。没有读取来档、重启、主动改写角色状态或改动摄影机。

P05 借用 M8 01 主路线的输入节奏并调整空中瞄准。P06 和 P07 继承生产测试中的触控方法及战斗输入。仅继承辅助方法，不执行测试的读档与伤害注入步骤。游戏固定 60 Hz，每两刻度保存一帧原画。输出 960×540、30 fps，无音轨。此为桌面 Godot 脚本实录，未测手机真机性能、人工操控或声音。

保留 main 下的原图 raw、来源清单 source.json、前后差异 drift.json、版本及运行命令 version.json、日志 godot.log、退出码 exit.json、轨迹 trace.json、摘要 hashes.json、完成标志 complete.json。来源核对含生产脚本和资源、仅用到的测试脚本及录制入口，排除导入缓存、uid 和其他四房独有的远景脚本。

media/linked.mp4 保留整段原速跟随画面。linked-1、2、3 均从同一批原帧按两次 P07 门口的连续时码划分。linked-check.json 保存实际时码、转码命令、逐帧时间戳与 PSNR 核对摘要及成片哈希。时码以物理刻度除以 60，原画编号除以 30，区间不含终点。转码从原帧按编号送入 FFmpeg，章节分割直接复制视频包并逐包核对，复现请使用上述 Python 命令。若仅转码失败，可保留原件并改用新媒体目录重跑第二条命令。

第三条命令从同批 JPEG 直转手机全片 linked-mobile.mp4，保留 960×540、30 fps，使用 H.264、CRF 19、最大码率 2850 kbit/s、缓冲 5700 kbit，启用 faststart。linked-mobile-check.json 记录输出摘要、实际压制命令、大小限制、逐帧时间戳核验和完整解码帧数。手机全片与三个原码流分段可分别使用。

## 本轮采集说明

录制过程中 production/rooms/play/README.md 变更，初次严格比对因该文档差异中止封存。保留原始 source.json 与 drift.json。复查过程用 `python3 "$F/linked_docs.py" "$R/main"` 逐文件重算，只在该说明文档为唯一变化且引擎正常退出、帧列连续时才允许补记 documentation.json 并完成封存。任何其他来源变化都将中止。转码前还会复核。正常复现无需此步骤。

| 片段 | 原画区间 | 说明 |
|---|---:|---|
| 完整片 | [0, 1818) | 从东口出发到回到风井上端 |
| 1 | [0, 601) | P05 穿风井，P06 开箱与攀升 |
| 2 | [601, 1481) | P07 两波、领取奖励与原路返门 |
| 3 | [1481, 1818) | P06 跨桥回落到 P05 |
