# P06 归巢反馈复测

[手机审阅](https://morning-gifts.zhipijun1996.chatgpt.site/) · [遭遇对照](encounter.md) · [决策与适用范围](../../docs/project/worklines/autonomy/return-gift.md)

正式口径见 `production/rooms/plains/p06/`。保留原甲虫。东岸的冲锋怪和固定踏石只出现在 `encounter.gd` 测试中。三档宝箱默认使用原图，候选用环境变量 `GUNMAN_CHEST_ART=dawn`。复用同一开盖时钟与出币位置。

## 验证与重录

从仓库根开始。使用项目锁定的 Godot，需 Linux X11 显示器 :187、FFmpeg、Python 3.11+、NumPy 和 Pillow。静态导入完成后再跑用例。下方完整复现会创建新目录，仅在空的 `build/m51` 中执行。已有材料请保留，另用干净检出。

```bash
set -euo pipefail
unset GUNMAN_CHEST_ART
bash tools/godot.sh --headless --path production --import
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p06.gd
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/world_coin_chests.gd
GUNMAN_CHEST_ART=dawn bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/world_coin_chests.gd
bash tools/m51/encounter.sh
for scene in nest chest-old chest-new atlas; do
    bash tools/m51/capture.sh "$scene" take
    if [ "$scene" != atlas ]; then
        python3 tools/m51/capture_render.py "build/m51/take/$scene" "build/m51/take/render-$scene"
    fi
done
python3 tools/m51/capture_manifest.py take take take take
```

`nest` 以原始触控输入走完归巢路线，只渲染送审的连续片段，`trace.csv` 记录完整输入响应。两条宝箱短片在西岸临时并排放置三种正式精灵，播放开箱动作和音效。它们验证视觉差异，领取、回访、净空等行为另用 `world_coin_chests.gd` 检查。

采集人与送审人分开。将 `build/m51/media/` 和本目录的 `index.html` 放在同一个站点输出目录内。对应 `manifest.json` 仅供校验，交付前核对版本、文件哈希与实际播放时长。
