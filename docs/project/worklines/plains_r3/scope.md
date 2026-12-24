# P11 第三轮 · 整房初稿亲审

[手机看四份原稿](https://plains-fieldbook.zhipijun1996.chatgpt.site/r3/) · [前一轮存档](../plains_r2/scope.md)

本批先由用户看图，再按这一轮的 01–04 逐稿复盘。编号随机分配，与前两批序号无关。停在 outline。未授权总监看稿、评议、二创或灰盒。需要继续试首稿时，另开独立批次，沿用亲审约定。

## 调度记录

保留从右口到左口的早期首访、无额外能力、水平落脚面、身体和常规镜头尺寸。四位作者各有一份匿名输入和两个只读入口。使用新会话，不带区域、工作名、历史、他案、上一轮评价或评分表。已交的旧稿仍在原地址。

这轮共同材料增加已核实的游戏能力。默认一个自由起点，其余三个各有一个开放问题。作者自行决定动线、空间构图、压力来源与节奏，按角色视野走完普通路线，在提交前自行改进。失手重试从首稿创作重点中移出，工程交付仍核对可达性、碰撞和状态。四份样本可以讨论倾向，不能据此单独归因。

[匿名分包与首稿直交](../../dispatch.md#开放四案的体验对照)适用于后续开放四案。若沿用本实验，保持入口条件一致，按新目录建队。图文、投递和队列只代表首稿阶段，未验证实际操控、碰撞、敌人行为或压力时序。

## 复核

[调度归档](initial.zip)包含原批次、首访合同、队列与按匿名编号保存的实际输入和当时的两个入口文件。coordinator 目录仅供调度复盘时查证，不能进入创作或手机页。在没有 build/m7-r3 的干净副本内运行以下命令。导出只读，不生成评审或选稿记录。

```sh
test ! -e build/m7-r3 || exit 1
unzip -n docs/project/worklines/plains_r3/initial.zip
python3 tools/work_room_queue.py build/m7-r3/queue status
python3 tools/work_draft_reader.py build/m7-r3/group build/m7-r3/reader
python3 tools/m7r2/drafts/pack.py build/m7-r3/reader build/m7-r3/mobile --edition r3
```

本轮批次前八位为 `d7271259`。归档 SHA-256 为 `1e4318e4a7550faf3c10d0897c90fcca392ddaae3fc8aba274a3274bba7b967b`。仅发布 mobile/dist/r3 内的图和阅读页。
