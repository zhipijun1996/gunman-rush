# 风铃平原 · M6.6–M6.9 实形审核与创作规划

首批六房的动态验证转入 [M7 回路](../plains_m7/scope.md)。[中文任务书网页](https://plains-fieldbook.zhipijun1996.chatgpt.site/world-agent.html)可直接复制，另有带 UTF-8 字节顺序标记的文本下载。

[手机图志](https://plains-fieldbook.zhipijun1996.chatgpt.site/) · [高清全图](https://plains-fieldbook.zhipijun1996.chatgpt.site/map.png) · [可转交的世界设计 Agent 任务书](world-agent.md) · [配套 22 房 JSON](../../../../tools/m69/data/handoff.json)

PLAINS-FIELD-M69 接续 codex/autonomous-workflow 的 33644da14。以游戏仓库[正式锁包](../../../../production/config/imported_world/current.lock.json) world-room-model-45 为准。M6.0–6.5 仅保留作创意比较。新图的地形边界和开口出自锁包，房内风物是制图插画，丝毫不能代替碰撞、落脚、战区、镜头或角色实走。七个区外接收房只展示与本区相接的门。用户本轮授权到纸面审查、创作计划和流程接入，未动正式游戏、V46、外部仓库、地图锁或存档。

## 新会话从这里接手

1. **M6.6**　按[世界分工](../../dispatch.md#世界交接与区域创作)查[当前世界和兼容要求](06-world.md)。地图团队持有世界源。给另一个会话转交任务书与样例即可。来自上游的附表应作为独立文件比对，先查锁版和变化原因。不要覆盖本地样例或把附表导入游戏。确有空间阻塞时先给出不改地图的方案，再报告最小修改与双方影响。正式改图经源仓库与[内容通道](../../../data/world/content_channel.md)处理。
2. **M6.7**　总监以[首程、支线、回访与失败](07-experience.md)判断实际需要。world 校核邻区和通路。地图上的同色开口也可能有不同的房内抵达条件。
3. **M6.8**　[职责及留白](08-room.md)和[匿名入口](06-brief.md)分开。调度按已有工作流派发。仅由总监与 world 核准必需条件和可选意图，再同步卡片、样例与当房指纹。分类按需要变化，不能变成人数或设计元素的固定配额。
4. **M6.9**　见[总监取舍和试段](09-direction.md)、[路线与逐站设计](../../../../tools/m69/data/region.json)和[同版房卡](../../../../tools/m69/data/rooms.json)。用户确认方向后，下一步拟按 P08 → P12 → P11 → P10 → P06 → P07 → P08 验证六间连续空间。基础动作先走，带壁攀再反向。保留已有两房，先测识路、失手与回家代价，未确认不批准灰盒或启动正式美术。

## 复跑

在仓库根目录执行。成图和页面放在 build/m69/dist。内置样例须与当前职责卡逐项一致。传入其他文件时检查结构并列出差异，不采纳、不写回。格式验证不能判定改图合理性。导出 PNG 需要 librsvg、Cairo 与中文字体，界面测试可复用 M6 的 happy-dom 21.0.4 和 Node.js 20+。

```sh
python3 tools/m69/source.py
python3 tools/m69/check_handoff.py
python3 tools/m69/test/handoff.py
python3 tools/m69/draw.py
python3 tools/m69/check.py
python3 tools/m69/build.py
npm --prefix tools/m6/test install --no-package-lock --ignore-scripts
node tools/m69/test/phone.mjs
PYTHONPATH=tests:tools python3 -m unittest test_work_plains test_work_room test_work_ideation test_work_mission test_work_duty test_dispatch_selection test_work_spatial
PYTHONPATH=tests:tools python3 -m unittest test_work_roles test_work_cast test_work_feedback test_work_grey_gate test_work_journey test_work_knowledge
```

收到另一会话的文件时，另运行 `python3 tools/m69/check_handoff.py /path/to/handoff.json`。待核差异由总监和世界负责人逐项比较，不直接投放给首轮作者。

## 反馈与证据

- [首轮输入独审](08-review.md)按所有房间实跑 22 个合同、88 条消息。旧版 P21/P22 的局部战斗裁框不能代替完整轮廓。针对单口返回、胜利确认和丢失的首开侧已重发核对。修改卡片后检查旧组封存，避免按另一版职责验收。
- [图面首读](09-first.md)误以为白色开口都能随时走。图上保留真实门色，另标 d014 与 d017 的房内攀墙方向、下落可行性和 d595 的钩索要求。[静图复核](09-visual.md) · [独立坐标和路线核验](09-check.md)。9 条路线 68 站共 59 次换房。941 个顶点和 60 个门端逐项比对，通过 21 个反例检查。
- [整段体验独审](09-experience.md)指出，绕完回路也可能是没找到回镇出口。总监在设计和网页中补上查塔后的辨路与失手对照。M7 留意 d014 下返和肩台奖励的条件不同。静态通路成立不证明动作、镜头与理解成立。
- 打包可对照 SHA-256 前缀，HTML 为 bfc9fa3063f7，SVG 为 d2f1e3e0dc1d，4096 × 3662 PNG 为 ffd08ff1880c，任务书为 75cb86d21e5b，交接附表为 b425714742c4。测试按 390 × 350 地图视口模拟 29 间房的交互、两侧入口、全部导览站、放大、复制与下载。托管预览中继 4173 超时，浏览器与手机触控未实测，静图小字可放大核读。
- 工作流测试两批 51 + 38 项通过。新增职责最初与灰盒门禁的旧遭遇表不一致，修订为新组按封存后的完整职责核对，旧组沿用旧协议。已补 P05 普通、P06 新旧及 P07 完整职责回归。附表另有 6 组测试，拒绝不匹配的来源、端口和字段，入站候选不自动写回。
