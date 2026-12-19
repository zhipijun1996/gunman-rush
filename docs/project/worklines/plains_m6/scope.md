# 风铃平原 · M6 区域提案

> 后续改按 [M6.9 V45 实形方案](../plains_m69/scope.md)接续。下文保留当时的假设、验证和待审状态。概念图仅用于对比，不作为制图、派工或施工的底图。

[手机图志](https://chimes-atlas.zhipijun1996.chatgpt.site/) · [高清全图](https://chimes-atlas.zhipijun1996.chatgpt.site/map.png) · [矢量母图](../../../../tools/m6/world.svg)

本次只交付区域设计，供用户决定是否进入连续灰盒。PLAINS-ATLAS-M6 接续 codex/autonomous-workflow 的 b0444bfed，世界基线 world-room-model-45，M5.6 仍可独立复玩。未改 production、冻结版、正式地图锁、存档或 V46。提案的空间、命名和连接不能直接导入，图中区外端仅标接缝。设计中的屏数表示目标视野下的概算，图上距离不用于计算角色跳程。

## 证据入口

- M6.0 [逐房旧版核验](00-review.md) 单列旧房实走与低血失败，不能算作新图试玩。
- M6.1 [方向与取舍](01-direction.md) · [四份匿名稿与初读](selection/index.md)。旧图审计和第一轮创作隔离。看完无署名空间图后才核对行动与世界条件。
- M6.2 [进度和通路](02-topology.md) · [路线源数据](../../../../tools/m6/data/plan.json)。区域作者负责拓扑，图、手机页与检查器按同一顺序引用边。
- M6.3 房间作者按旅程细化 [两岸](../../../../tools/m6/data/rooms-1.json)、[镇与东路](../../../../tools/m6/data/rooms-2.json)、[地下与再访](../../../../tools/m6/data/rooms-3.json)。在图志点房间读本房的尺度、镜头、挑战、退路与回访。
- M6.4 [地标与环境](04-light.md) · [片区色谱](../../../../tools/m6/data/light.json)。绘图与图志交互分工，图面位置供辨路，机制与进度以路线数据为准。
- M6.5 [状态与负例](05-check.md)。

## 审核与返工

- [动作压力推演](03-stress.md)记录返工前的反例。以图志房卡为新版，避免把旧拦路条件读成现行方案。
- [首次读图的图片](selection/first-read.png)与[原始观察](05-first.md)留在同一版。[修订后画面复核](05-visual.md)、[独立探索推演](05-exploration.md)与[总监交接](05-handoff.md)分开记录。
- 可由图志的路线页逐站查看行动。首条导览进镇见米拉后再去塔。另一条进镇先绕过交谈，调查后才回来见米拉。G01、F08、G05、F16 的反向来访是假定具备相应进度的起点，不代表已经完成相邻区域。

## 复跑

在仓库根运行。Python 3 生成地图并验证逻辑和几何，高清图导出需要系统 librsvg、Cairo 和中文字体。页面包为静态文件，离线交互测试用 Node.js 20 或更新版与单独目录中的测试依赖。

```sh
python3 tools/m6/draw_map.py
python3 tools/m6/check.py
python3 tools/m6/test/geometry.py
python3 tools/m6/build.py
npm --prefix tools/m6/test install --no-package-lock --ignore-scripts
npm --prefix tools/m6/test test
```

图志入口为 `build/m6/dist/index.html`，同目录有 map.png 和 world.svg，打包摘要为 `build/m6/ui/bundle.json`。动过拓扑需由绘图作者重对每条线，不能只换房间名称或边的顺序。打包后同步检查按来向显示的文案。UI 测试使用模拟视口及 DOM，不替代浏览器排版与触控。托管预览中继 4173 超时，尚未在浏览器或真机核验。

交付包 SHA-256 前缀为 HTML 5cfb98dfaaba、SVG ce6a91a09912、4096 × 2298 PNG 3d32dbbd8887。路线模型、成图几何、页面交互均退出 0。11 项进度反例被拦截。另取错端、穿房、旧门牌和重号四个临时 SVG，几何脚本均拒绝。离线交互覆盖 72 个通道端、7 条导览的 77 站、5 个片区、6 段概览和模拟缩放。项目检查 check_docs、check_quality、work_knowledge check 与 ci --check project 均退出 0。

下一步由用户确认区域方向及试段。若获认可，按[总监交接](05-handoff.md)准备 M7 连续灰盒。按真实角色尺寸和跟随镜头实测，再决定几何、跨房衔接及迁移方式。正式美术另行验收。
