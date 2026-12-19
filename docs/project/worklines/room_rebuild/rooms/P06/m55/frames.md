# P06 归档视频与首遇取样

|片段|生产提交|站点原片|归档副本|复核范围|
|---|---|---|---|---|
|归巢|339c0da16|[324 帧](https://dawn-beetle.zhipijun1996.chatgpt.site/media/nest.mp4)|[nest.mp4](../pre-contact-fix/nest.mp4)|只代表该版的画面与匿名 A。新版仅[无画面轨迹复测](nest-replay.json)。|
|甲虫|61896db08|[304 帧](https://dawn-beetle.zhipijun1996.chatgpt.site/media/beetle-61896db08.mp4)|[beetle.mp4](beetle.mp4)|新录，另见[接触复测](contact.md)。|

两条归档副本保留了 1280 × 720、30 fps 的全部画面时码和原声。视频有损压缩，颜色与细节可能变化。旧甲虫片曾在下降途中提前判定落地，[复测退回](../pre-contact-fix/contact.md)，未纳入上述入口。旧首遇收据中的匿名 B 只对应退回版。

## 按相同帧号重新取样

在仓库根运行以下命令。脚本先核对两条归档副本的 SHA-256，再按首遇记录的零基帧号输出到新目录。需要 Python 3 和 FFmpeg。首遇 JPG 来自录制原件，重新取样只能复现时点与构图，不能替换封存的文件摘要。

```bash
python3 - <<'PY'
from pathlib import Path
import hashlib, json, subprocess, tempfile

base = Path("docs/project/worklines/room_rebuild/rooms")
old = json.loads((base / "P06/pre-contact-fix/review.json").read_text())
current = json.loads((base / "P06.json").read_text())
out = Path(tempfile.mkdtemp(prefix="p06-"))
for clip in [old["capture"][0], current["capture"]["beetle"]]:
    item = clip["archive"]
    path = Path(item["path"])
    assert hashlib.sha256(path.read_bytes()).hexdigest() == item["sha256"]
    selection = "+".join(f"eq(n,{n})" for n in clip["stills"])
    subprocess.run(["ffmpeg", "-v", "error", "-n", "-i", str(path),
                    "-vf", f"select='{selection}'", "-fps_mode", "vfr",
                    str(out / (clip["mode"] + "-%02d.png"))], check=True)
    assert len(list(out.glob(clip["mode"] + "-*.png"))) == len(clip["stills"])
print(out)
PY
```
