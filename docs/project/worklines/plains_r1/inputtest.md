# P11 同手势复测

**12 次回放均未复现 late6 漏反冲。** 基线 6d90739c7，实验室 29eea842，Godot 4.7.2 gunman_sd1，无头 1280×720、30 fps、60 Hz，d013。原始 ink/late6 与 late7 的输入及轨迹到 dt289 一致。dt290 首次分歧，原 late6 的 vy 为 -397.33，late7 为 -1100。

在仓库根用 `M7_OUT=build/m7-r1/inputtest/$n M7_REPLAY=$tape bash tools/m7r1/run.sh late`。两份 ink 对应的 tape.csv 各回放一次，另将共同前 28 行加 dt328 的 end 保存为 inputtest/prefix.csv，串行回放 p1 至 p10。全部输出轨迹至 dt328 与原 late7 逐字节一致。前缀均退出 0。late7 退出 0，全程轨迹及存档一致，过 P10/d012。late6 未过门，原带结尾 failed 会直接使回放退出 1，不能据此判定漏反冲。

生产 InputRouter（production/game/platform/input/input_router.gd 第 168–180 行）按实际经过时间过滤超过 100 ms 的动作。录带不含排队耗时和动作消费结果，无法确认原失败原因。保留偶发风险，不能推断设备表现。
