# 晨潮 · A1.5 制作对照

[手机整房对照](https://clock-whole-room.zhipijun1996.chatgpt.site/tide/?view=atlas&all=1) · [右铃局部](https://clock-whole-room.zhipijun1996.chatgpt.site/tide/?view=frames&shot=0547&all=1&zoom=1) · [同步录像](https://clock-whole-room.zhipijun1996.chatgpt.site/tide/?view=film&all=1) · [首遇、独审与总监记录](observations.md)

用户指定以 [A 晨潮](../art1/a/direction.md) 为基础，比较同一个已认可灰盒在不同制作方式下能达到怎样的效果。本次有明确参照，不能当成无参考首创。全程隔离在实验目录，没有把风格、角色、资源或地形写入正式游戏。

| 版本 | 交付 | 要看什么 |
| --- | --- | --- |
| V1 | 直接载入 A 的原始 look.gd | 实机基准。1.6 倍静态底层缓存改善导出速度，边缘采样与 A1 的逐笔直绘可能略有差异 |
| [V2](v2/direction.md) | 独立作者深化代码笔触、翼纹、帆叶、草木与飞鸟 | 纯代码能否在运动中保持层次，机关状态能否从小尺寸读出 |
| [V3](goal/direction.md) | 概念作者用整房和同角度画面作参考，另绘整房、右铃与归巢图 | 自由绘制时能得到什么造型。近景各自重绘，非裁切。原稿保留几何偏差，未导入为游戏关卡 |
| [V4](v4/direction.md) | 主美术师与物件作者分工，使用单独生成的远景、岩体材质、角色和[透明图集](v4/props/README.md)，在 Godot 中分层合成 | 透光、铜件、落脚线、鸟巢和铃锤在游戏里如何共存 |

V2 与 V4 各自依据同一原版独立制作。V3 供评审时对照，未整图贴进 V4。各版在人物造型和装饰上也有变化，属于生产方案比较，不能把所有差异都归因给绘图工具。跨房生产时间和手机运行时性能仍然未知。

## 实验和交付范围

- 沿用同一隔离场景、碰撞、甲虫、开关、升降、角色控制和相机。原场景继续计算状态，隐藏原画面。固定 60 Hz 运行 rescue，记录位置、操作和状态。三版贴图都只观察同一个时刻的游戏事实。
- 每版 4720 × 2720 开场全景，另有 11 张 1280 × 720 跟随镜头。世界视野 800 × 450，角色占位 24 × 36。网页使用 WebP，局部模式仅通过 CSS 将同一位置放大 2.5 倍。
- 全景直接绘制。录像和跟随图先在游戏内绘制整房静态景层，按世界坐标放回。V2 近景用透明 SubViewport 缓存，保留独立帆叶在前后层之间转动。多张全尺寸纹理有额外显存成本。录制按游戏时钟逐帧推进，云端使用软件渲染，不是设备帧率测试。
- 三版从底口到归巢再回底，每两物理帧采一帧，0 至 2174 共 1088 帧。各自从引擎画面导出并编码为 30 fps 的无声 H.264。同步版按顺序纵排三路录像、另加版本号。没有插帧或用全景移动模拟跟随。奇数时刻 225、547 只在静帧对照中导出。
- 这次发现旧导出检查要求录像也留第 547 帧，与偶数采样不符。保留完整采集结果，分离编码与校验，修改了启动脚本尾部检查。录像指纹里的 run.sh 指向采集时启动器，场景、绘制器和素材没有在导出后改动。独审和总监按图评议，未声称操作过全程。

## 复现

使用项目锁定的 Godot、X11、Python 3、FFmpeg 与 ffprobe。显示器需支持 4720 × 2720。仓库根执行，已有同版本临时工程就跳过 stage，另设自己的 DISPLAY。build/art15 需留约 2 GB 临时空间。

```bash
bash experiments/space2/run.sh stage
for id in v1 v2 v4; do
  bash experiments/art15/run.sh "$id" review || exit 1
  bash experiments/art15/run.sh "$id" film || exit 1
done
python3 experiments/art15/encode.py sync
python3 experiments/art15/verify.py
python3 experiments/art15/motion.py
```

预检可单独跑 `bash experiments/art15/run.sh v2 proof`，只看全景与四张跟随图。重编码可直接用 `python3 experiments/art15/encode.py v2`。复用构建目录时，以新运行的日志、图像、输入摘要和影片共同确认版本。只有全新输出目录才能用 --follow 跟随编码。

[原始对照记录](results.json)保存这次导出的素材、静帧、回放及视频指纹。verify 核对三份完整轨迹、相机与角色采样、画面规格及解码帧数。motion 检查[同步误差](motion.json)，将纵排版与各自录像按行对齐，在不同偏移量检查亮度差。该方法能定位时间偏移，不代签动态可读性。
