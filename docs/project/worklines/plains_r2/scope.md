# P11 第二轮首稿由用户亲审

[手机看图](https://plains-fieldbook.zhipijun1996.chatgpt.site/r2/) · [调度归档](initial.zip)

本轮为 R2 第二批，标识 ddb0a96b。第一批 579c700c 已全退，两个批次的编号彼此独立。旧灰盒保留作历史记录。用户希望亲自审核初版，与主调度逐轮复盘，直至出现满意的初版。

总监在用户提出暂停前给过开放问题，未看本批作品。四名新作者独立构思，按首访动作事实设计。当前停在 outline。只交付 01–04 原图和作者说明，保留这次匿名顺序。暂不派总监、顾问或独审，不选稿，不制作灰盒。

收到反馈后按轮次和编号记录用户的观察与理由。用户愿意对照时再核对原始输入，区分任务给得不合适、作者构思弱和图面没说清。一次只验证最重要的假设。继续试稿时另开独立批次，保留历次记录，沿用亲审，直到用户明确恢复总监流程或授权下一阶段。详见[首稿直交](../../dispatch.md#用户直接看初版)。

## 调度恢复

仅在没有 build/m7-r2 的干净副本中执行。归档含旧批次、队列和本批投递资料。coordinator 仅供主调度在复盘时核对，避免将其发送给创作者或带入展示页。

```sh
test ! -e build/m7-r2 || exit 1
unzip -n docs/project/worklines/plains_r2/initial.zip
python3 tools/work_room_queue.py build/m7-r2/queue status
python3 tools/work_draft_reader.py build/m7-r2/group2 build/m7-r2/reader
python3 tools/m7r2/drafts/pack.py build/m7-r2/reader build/m7-r2/mobile
```

归档 SHA-256 为 `ecc55a42633ed6ebadced67daed37501dbe47ed789f5c69e63dfa263861e6930`。送审只使用 mobile/dist/r2 目录。只读导出不改变队列，也不代表任何验收。
