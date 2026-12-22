# 动态灰盒交付与美术许可

风铃平原按 [M9 旅程](journey.md) 核整区进度。P19 的 02 与 P05 的 01 仅灰盒通过。全区灰盒通过并获美术许可后统一派工，单房命令不核整区。

调度者在同一封存组运行。普通房无需专项表，沿用原首遇、专业独审和总监流程。带硬职责的房间另派一名未参与创作、首遇和其他审核的复核者。先给原始来源和用户决定，再给本版职责与实走材料，先独立观察，勿转发他评。总监最后看全部结果。用户要求先看灰盒时，交付手机可看整房图和原速实机录像后停下。

```sh
group=build/本轮
python3 tools/work_spatial.py "$group" status
python3 tools/work_grey_gate.py "$group" status
python3 tools/work_grey_gate.py "$group" user build/暂停.json
python3 tools/work_grey_gate.py "$group" submit build/成果.json
# 按原流程封存首遇，再接收专项独审
python3 tools/work_grey_gate.py "$group" review build/职责.json
# 常规独审和总监裁决仍由 work_spatial.py 收取
python3 tools/work_grey_gate.py "$group" status
```

按本房职责挑最能推翻判断的实测，沿用原报告。先保留无提示的正常走法，可选路线另取证。若主路应有威胁，工程另备只移除该威胁的对照，玩法复核在同一来向和状态下比较哪一步的选择或代价发生变化。门段只标开口，工程用真实身体试通行和偏出门段，核对可见收口与碰撞。跨房学习从上房真实末态连续走到下次运用，未接通就保留待证。对照版标明差异，单独留存，不替代当版证据。

所有 JSON 均带本版 `fingerprint`，路径从仓库根起算。工具复用空间封存校验并将新增报告、来源和日志的哈希绑定到组内 `grey_gate.json`。每份报告独立留存。留存本版源文件快照，以免下一版修改覆盖凭据。

- `submit` 另填 `creators` 全部创作者身份列表、`traces` 同版实机记录路径列表和 `cast` 对象列表。每个对象填 `name`、`source`、`behavior`。库内可引定义文件，原创可引实现或实测行为记录。写清在组合中如何影响行动，不指定物种或编排。
- `review` 另填 `reviewer`、`basis`（play、realtime 或 frames）、`verdict`（pass 或 rework）和 `checks`。以 status 的 `duties` 各键为索引。每项填可重查的 `segment`、具体实测与反例 `notes` 和同版日志或录像路径 `evidence`，战时镜头引录像。通过需覆盖全部，退回可只报失败项。抽帧仅支持该帧观察，连续体验仍须原流程实操或原速核验。
- `user` 另填 `decision`（hold、approve_grey 或 approve_art）、`reference` 用户消息定位和 `quote` 原话。只据用户的明确指令记录。普通房已获范围授权时可引用覆盖本版的原消息，无需逐房请示。只批准灰盒用 approve_grey。用户要求暂停立即记 hold，重新批准须有新消息。工具校验文件、标识和裁决顺序，调度者核对身份与用户原话，独审者核对事实。

P07 需实测封闭两端、波间不解封、同波共同施压、固定镜头覆盖和切换。分别核对清场后的物理解封、主动确认写入胜利、写入前受阻和写入后实际通行。还要失败重试、已胜复访，核对复位范围和重复结算。报告条目示意如下。

```json
{"出口放行":{"segment":"东口，日志 1320 和 1520 步","notes":"清场后先试东口仍受阻，主动确认后再走才过缝。","evidence":"build/本轮/steps.csv"}}
```

专项退回交总监在原流程记 rework，重建后重新取证。改版不继承批准。正式美术派工前，须在全部通过并收到用户明确许可后用 `user` 登记新消息，再运行 `python3 tools/work_grey_gate.py "$group" art`。仅退出码 0 表示本版可派工。此命令只核验，不启动制作。

封闭战的镜头复核沿用[遭遇流程](flows/encounter.md)。看入场、贴边、换波与解封，比较普通倍率和战时倍率、门的实体外沿和画边。单屏战优先平移到位，保持角色尺寸，核对两侧是否还有无用留白。多屏战按实际需要复核跟随、遮挡和画外威胁，不套用单屏数值。
