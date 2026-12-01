# G12 配重双台

A 或 B 单侧承载时该侧下降，另一侧上升。两侧都空时按归位速率回到初始共享进度，两边同时受载时保留进度。上端点、行程和尺寸可以分别编辑；任一成员下一步受阻时整组等待。

两端封闭滑轮共用一根桁架，区域材质贯穿桁架的上下弦和斜撑。吊链垂到各自台面的轴销。吊链逐节绕过滑轮，绞盘随实际配重进度收放。铜缘、铆接横梁和绞盘使用现有原生纹理。[绞盘图集与来源](../../../production/assets/plains_v07/manifest.json) · [绘制入口](../../../production/game/presentation/world/carrier_hardware.gd)

制作粮秤可在预组创建项选择 `rigging_style=stepped_drum`。把驱动放在能承重的横梁下，按两盘的上端、行程和宽度布置。木盘、吊耳、系索与同轴卷筒随该组生成。大绳槽收进的绳长与小绳槽放出的绳长之比等于两盘的行程比。[阶梯卷筒](../../../production/game/presentation/world/stepped_drum_rig.gd)

[定义与可配参数](../../../production/config/world_elements/definitions/assembly.counterweight_pair.json) · [设计定稿](../失序之钟_预组与组合推荐.md) · [真实角色验证](../../../production/tests/carrier_library.gd)
