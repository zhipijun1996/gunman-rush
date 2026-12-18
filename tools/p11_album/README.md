# P11 手机审看页

只接受 `tools/p11_herd/record.sh` 成功完成的整批目录。以下示例在仓库根目录执行。输出目录必须是新路径，校验报告、截图和日志均留在目录外。成品将 `sample` 阶段改为 `art`，逐幅核对新版本动作与题注。构建不含发布或试玩。

```bash
batch=/dev/shm/herd/film/coin3
work=/dev/shm/herd/art/album
mkdir -p "$work"
python3 -B tools/p11_album/pack.py "$batch" "$work/sample" --stage sample > "$work/sample.json"
TMPDIR="$work" node tools/p11_album/verify.cjs "$work/sample" "$work/sample.json" "$work"
```

- 浏览入口为 `index.html`、`index.html#map`、`index.html#frames`。直达 `index.html#transform` 会停在同行片段的 1.9 秒，播放后自然结束。页内「角兽变身」会从该处按当前速度播放。变速仅作用于网页播放器。首屏取同版原帧作封面和精选分镜。输出目录仅含网页、原转码、全景和无损 WebP。报告含输入路径、摘要、物理刻、视频帧号和对照误差，请勿与页面一起外发。
- Python 3.11+、NumPy、Pillow、FFmpeg、ffprobe。沿用 `p11_delivery.pack` 的媒体检查。分镜取自原 AVI，按绘制表映射动作，未裁切、未叠字。比对对应分段及连片帧，并将导出图逐像素回读。片中时间为该段原片起点至所选帧的秒数。
- 验证使用 Node、Playwright 和 Chromium（可设 `CHROMIUM`）。浏览器请求由本地文件在内存中应答，无需启动服务。省略第三个参数可跳过手机模拟截图。此验证不覆盖实际部署、手机硬件或 Safari。
