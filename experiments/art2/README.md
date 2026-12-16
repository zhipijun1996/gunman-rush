# 晨潮 · A2 完整视觉样板间

[整房图](https://clock-whole-room.zhipijun1996.chatgpt.site/dawn/?view=atlas) · [同机位镜头](https://clock-whole-room.zhipijun1996.chatgpt.site/dawn/?view=frames&shot=0556&compare=1) · [同步实机录像](https://clock-whole-room.zhipijun1996.chatgpt.site/dawn/?view=film&compare=1) · [分层对照](https://clock-whole-room.zhipijun1996.chatgpt.site/dawn/?view=layers&shot=1620)

风铃平原的单房间视觉实验。沿用已确认的 [Space2](../space2/) 房间和 [A1.5 V4](../art15/v4/) 的画面基础。正式 V45 项目、世界布局、输入、角色参数、房间几何和玩法判定均未修改。当前只交付浏览与录像，尚未将实验渲染器接入正式发行版。

| 阶段 | 实际交付与观察点 |
| --- | --- |
| A2.0 | [总监方向](intent.md)与[合成接口](contract.md)。沿镜头从谷底到高处，用冷雾、粉金草浪和明亮天空区分高度。 |
| A2.1 | [V45 正式角色](actor.md)和玩家表现挂点。保留原控制器，移除实验标记。看 0170 起跳、0380 跑动与 0556 反冲。 |
| A2.2 | [五层草坡与七座风车](vista/README.md)。全景使用固定参照，游玩时分层视差。最远小风车留在天幕。 |
| A2.3 | [风场](wind.gd)使坡面、旗穗、近草、花屑和反光按世界位置变化。走动、起跳与落地扰动脚边。 |
| A2.4 | [动态光影](light/notes.md)让两座大风车的帆影随角度转动，踏面参与遮挡，角色整体受光。侧壁和细叶未逐物求影。 |
| A2.5 | 步幅与落速影响扬花，反冲激起近身碎屑。敲铃风痕使用当时的人物位置，不改变事件判定。 |
| A2.6 | [机关与归巢](stage/README.md)。0940 右翼先亮，1440 双翼待乘，1620 升降，1840 雏鸟飞向巢，落稳才扬花，2160 回到底口。 |
| A2.7 | 分层调色与局部雾光，收住支架、旗绳与花穗的对比度，留出面具、白鸟、铜铃与踏面的读图空间。没有全屏后期滤镜。 |
| A2.8 | [首遇与独审](observations.md)、[总监复审](verdict.md)及[技术核验](results.md)。先修短边采样与三角化，再依反馈补底口下穿标记、击铃短弧，整条路线重新录制。 |

## 交给下一个房间

合流后按需查[美术与技术制作交接](craft.md)。[本区接续](../../docs/project/worklines/autonomy/dawn-handoff.md)单列用户认可范围与待测项。

## 复现

需要仓库的 Godot、X11、Python 3、带 libx264 和 drawtext 的 FFmpeg、ffprobe。无桌面时可在独立显示上启动 Xvfb，建议 4800×2800、24 位色。默认使用 :176 和 Mesa 软件渲染，已有桌面可设 DISPLAY。使用新的构建目录，已有隔离副本时跳过 stage。运行时不应同时改动来源文件。

```bash
set -e
bash experiments/space2/run.sh stage
# 若已有匹配的 V4 录像与轨迹，跳过以下两行
bash experiments/art15/run.sh v4 review
bash experiments/art15/run.sh v4 film
bash experiments/art2/run.sh atlas
bash experiments/art2/run.sh review
for layer in light wind depth; do bash experiments/art2/run.sh switch "$layer"; done
bash experiments/art2/run.sh film
python3 experiments/art2/encode.py
python3 experiments/art2/encode.py --sync
bash experiments/art2/run.sh bench
python3 experiments/art2/verify.py
```

本地交互入口为 `bash experiments/art2/run.sh play`，需要桌面显示，使用实验房间的键盘输入。画面隐藏旧诊断层和触控界面。离屏录像使用原 rescue 自动输入与跟随镜头。每秒 60 次物理更新，以 30 fps 录制偶数 tick。额外导出 0225、0547 两个奇数 tick 供逐帧审核，影片不插帧。对照视频只缩放并上下排列同一帧号的两版，加版本标签。原片均为无声。

输出在 build/art2。switch 只切单层。light 移除光影和角色受光，wind 移除近景风场特效与扰动，保留远景风车等时间动画，depth 锁定远景视差。三者均不改变玩法。画面可复查，静帧无法证明风的速度、转场节奏或交互性能。
