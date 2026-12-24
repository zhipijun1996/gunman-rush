# A1 盲创交付接口

只读本页、同目录 brief.md、experiments/space2/layout.json 和派工入口。每人独占自己的字母子目录。交付原创、可复用的 Godot 4.7 可运行整房美术方案。不得访问引擎中的旧视觉、外图、其他作者、候选或复盘。可以在自己的目录写其他模块，资源路径用 res://art1/自己的字母/…。

## 宿主

交入口 look.gd，extends Node2D。宿主已隐藏全部旧画面。每个受检物理帧后调用一次 func present(g: Dictionary, s: Dictionary) -> void，参数为 layout.json 解析后的几何与本帧实机状态。保存成员变量并 queue_redraw()。首帧可分离静态层与动态层。使用世界像素坐标，禁止改相机、碰撞、状态或树中其他对象。帧号从0开始，受检帧未必连续，动画按时间取值，随机需确定种子。编辑器静态类型容易出错，Variant 用显式类型或 =，避免 := 推断失败。独立区域表达，不使用文字、UI或构图注释。

- s.tick 为 int，s.time 秒，s.center 为镜头中心 Vector2。全景时 s.atlas 为 true，以同一尺度构图，在初始态拍摄，角色也要画。实机为 1280×720，对应 800×450 游戏坐标。全景 4720×2720。
- s.hero 角色中心 Vector2，s.velocity 速度 Vector2，s.floor 落地 bool，s.face 面向 ±1。玩家24×36，脚底比中心低18。s.bug 甲虫脚中心 Vector2，宽44高42，s.bug_state 数字 0 静候，1 接触预警，2–5 移动，6 落坑。
- s.L、s.R 为各铃状态字典，.state 数字 0 初始 1 已响风在路上 2 到位，.age 秒，.wave 风头 Vector2，.hoist 渡板展开程度0–1。铃舌作用点 g.L.bell 及 g.R.bell 是数组 [x,y]。两岸 .dock 矩形在状态2才承重。s.bridge 数字 0 闭合可站、1 预警、2 将开、3 敞开；s.shortcut 布尔，通路展开才承重。s.latch 为 true 表示左闩打开，否则 x134,y575–768 封口，钩点 g.hooks[0]。
- s.phase 为 bound 未解锁、ready 可登、rising 上行、high 停靠、joining 雏鸟离篮、home 团聚、returning 返程。s.age 该态秒数，s.deck 当前升降顶面 Rect2，s.nest 巢台 Rect2，s.saved 布尔值由 joining 开始为真。joining 持续1.4秒，之后幼鸟留巢。鸟、升降台、绳、机关、地形、敌人、角色和光效均需由本方案绘制。
- g.poly 均为按顺序的二维点数组，是真实实体，其中也有桥梁和塔架。g.oneway、g.shortcut 为 [x,y,w,h] 数组的列表，g.bridge 是两个端点。可通行路径、实体剪影、着力边和真实出入口要对应。保留开阔风感与可读性。无遮挡的底图须覆盖世界四角。

## 预检与提交

在仓库根用 bash experiments/art1/render.sh 字母 proof 自测。无须重建工程。将真实 Godot 预检图输出 build/art1/字母/proof/ 下 atlas.png、0080.png、0547.png、1620.png、1930.png。命令准备好后调度会通知。不得查看别人的目录。交 direction.md 简述全局风格、该区域独有表达、迁移到另一区如何变化、动态和后续实现代价。只提交源文件给调度，不要自己提交 git。
