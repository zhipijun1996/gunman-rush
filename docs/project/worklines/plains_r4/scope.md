# P11 第四轮 · 两份新作与两份原样对照

[手机看四稿](https://plains-fieldbook.zhipijun1996.chatgpt.site/r4/) · [第三轮原件](../plains_r3/scope.md)

用户希望只新作两份，保留四份整房图供本人审核。第三轮收到的是对整批的反馈，未指定哪两份通过。本轮按创作起点保留自由构思和沿途局面变化这两种对照，与选稿无关。

| 手机编号 | 材料 |
| --- | --- |
| [01](https://plains-fieldbook.zhipijun1996.chatgpt.site/r4/#01) | 独立新作 |
| [02](https://plains-fieldbook.zhipijun1996.chatgpt.site/r4/#02) | 第三轮 02 原图与原文 |
| [03](https://plains-fieldbook.zhipijun1996.chatgpt.site/r4/#03) | 第三轮 03 原图与原文 |
| [04](https://plains-fieldbook.zhipijun1996.chatgpt.site/r4/#04) | 独立新作 |

两位新作者各从新会话开始，只给各自匿名任务和创作入口。首访仍从右到左，空间、动作、镜头、进度和游戏知识同第三轮。各自有一个可放弃的开放问题。调度另向两人同样说明了用户要探索创意上限，鼓励自由尝试不同的空间和行为关系，按实际视野、操作可行性和普通走法自行打磨。旧作品、用户对旧稿的评价与对照稿均未作为输入。保留第三轮通用创作方法，本轮问题仅限本次实验。

当前停在 outline。用户按**第四轮手机编号**反馈。不同批次的同号新稿无对应关系。未授权总监初读、选稿、二创或制作。未实测动态玩法。对照来自既有作品，无法单独分离提示和作者差异的影响。

## 调度恢复

[批次归档](initial.zip)保留队列、封存图文、公开展示材料和投递输入。仅在没有 build/m7-r4 的干净工作副本执行。presentation.json 的 display_to_sealed 将手机编号映射到本次队列的匿名编号。原样对照沿用第三轮手机编号，新稿按封存随机顺序占用其余两个编号。核对四份的绑定后，只交 reader 给送审角色。coordinator 只供调度在用户看稿后复盘，不能交给创作者或放上手机页。

```sh
test ! -e build/m7-r4 || exit 1
unzip -n docs/project/worklines/plains_r4/initial.zip
python3 tools/work_room_queue.py build/m7-r4/queue status
python3 tools/work_draft_reader.py build/m7-r4/group build/m7-r4/raw
python3 - <<'PY'
import json
from pathlib import Path
base = Path('build/m7-r4')
codes = json.loads((base/'presentation.json').read_text())['display_to_sealed']
assert set(codes) == set(codes.values()) == {'01', '02', '03', '04'}
for display, sealed in codes.items():
    for folder, ext in [('outline', '.md'), ('outline', '.svg'), ('details', '.md')]:
        assert (base/'reader'/folder/(display+ext)).read_bytes() == (base/'raw'/folder/(sealed+ext)).read_bytes()
PY
python3 tools/m7r2/drafts/pack.py build/m7-r4/reader build/m7-r4/mobile --edition r4
```

第四轮批次前八位为 `b1d95d0e`，归档 SHA-256 为 `6a721a7e6bc9c7472b3fd35abe6f7daa31aaa8b60d02f213876f8c9723718383`。原画保留作者独立取景，其中一张在相同的房间边界外留了等宽边距。
