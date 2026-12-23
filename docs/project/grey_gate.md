# 动态灰盒交付与美术许可

风铃平原按 [M9 旅程](journey.md) 核整区进度。[本轮授权](worklines/plains_m12/scope.md)覆盖五房。获准的灰盒直接沿同一房源按[《晨潮》最终规格](../bible/dawn_style.md)制作。历史批准按原记录保存，不追填新版核验。

调度者在同一封存组运行。普通房免硬职责专项。每房均保留首遇、专业独审、质量主审和总监流程，并完成下方制前核验。带硬职责的房间另派一名未参与创作、首遇和其他审核的复核者。先给原始来源和用户决定，再给本版职责与实走材料，先独立观察，勿转发他评。总监最后看全部结果。用户要求先看灰盒时，交付手机可看整房图和原速实机录像后停下。

```sh
group=build/本轮
python3 tools/work_spatial.py "$group" status
python3 tools/work_grey_gate.py "$group" status
python3 tools/work_grey_gate.py "$group" user build/暂停.json
python3 tools/work_grey_gate.py "$group" submit build/成果.json
# 按原流程封存首遇，再接收专项独审
python3 tools/work_grey_gate.py "$group" review build/职责.json
# work_spatial.py 先收常规独审。每房均由本版 art_review 交制前报告
python3 tools/work_grey_gate.py "$group" production build/制前.json
# 回执齐全才由 work_spatial.py 收总监裁决
python3 tools/work_grey_gate.py "$group" status
```

按本房职责挑最能推翻判断的实测，沿用原报告。先保留无提示的正常走法，可选路线另取证。若主路应有威胁，工程另备只移除该威胁的对照，玩法复核在同一来向和状态下比较哪一步的选择或代价发生变化。门段只标开口，工程用真实身体试通行和偏出门段，核对可见收口与碰撞。跨房学习从上房真实末态连续走到下次运用，未接通就保留待证。对照版标明差异，单独留存，不替代当版证据。

所有 JSON 均带本版 `fingerprint`，路径从仓库根起算。工具复用空间封存校验并将新增报告、来源和日志的哈希绑定到组内 `grey_gate.json`。每份报告独立留存。留存本版源文件快照，以免下一版修改覆盖凭据。

- `submit` 另填 `creators` 全部创作者身份列表、`traces` 同版实机记录路径列表和 `cast` 对象列表。每个对象填 `name`、`source`、`behavior`。库内可引定义文件，原创可引实现或实测行为记录。写清在组合中如何影响行动，不指定物种或编排。
- `review` 另填 `reviewer`、`basis`（play、realtime 或 frames）、`verdict`（pass 或 rework）和 `checks`。以 status 的 `duties` 各键为索引。每项填可重查的 `segment`、具体实测与反例 `notes` 和同版日志或录像路径 `evidence`，战时镜头引录像。通过需覆盖全部，退回可只报失败项。抽帧仅支持该帧观察，连续体验仍须原流程实操或原速核验。
- `user` 另填 `decision`（hold、approve_grey 或 approve_art）、`reference` 用户消息定位和 `quote` 原话。只据用户的明确指令记录。普通房已获范围授权时可引用覆盖本版的原消息，无需逐房请示。只批准灰盒用 approve_grey。用户要求暂停立即记 hold，重新批准须有新消息。工具校验文件、标识和裁决顺序，调度者核对身份与用户原话，独审者核对事实。

## 美术可实现性与物理接缝

先由独立 art_review 在原空间组判造型。沿无标注实走初读，再用全景与同版机位对照。平台、危险与空隙在整图里构成怎样的轮廓？走近看局部，形体怎样衔接？整图构图或局部造型任一失效，在原报告写 `verdict=rework`，用 `segment`、`notes` 定位形体关系与影响。无需等到影响通行、辨认或贴图。`production` 另核落地条件，不能覆盖造型退回。

合流后才看工程约束。工程以正式装配制作动态灰盒，保留稳定 ID、碰撞、相机、状态和视图接口。首稿与初选不发库、邻房答案或制作清单。首遇先封存。画面独审先盲看，再对照正式美术基准、实走、工程日志与全景，独立判断画面能否真实表达现有玩法。玩法独审另走两向，交定前互不看结论。无需灰盒提前精绘，也不限制材质、造型或解法。

`build` 从锁包物理门和当前房源取 `interfaces`，含已接邻房 `connected`、未接接口 `pending`、正式入口映射 `entries` 和房源摘要 `sources`，一并进入构建指纹。风铃平原查[七房入口](../../production/rooms/play/README.md)，旧战役占位不能冒充邻房。未接门核本侧边界、条件和预留空间，记录待验，不签双向。邻房接入或两侧房源改变后，旧记录的 `production` 变为 `stale`，须按受影响范围重建复验。

`production` 交 JSON，必填同版 `fingerprint`、已封存的 `art_review` 同一 `reviewer`、`basis`（play 或 realtime）和 `verdict`。通过填 pass，另附下列内容。

- `art` 对象写 `silhouette` 实体边界、单向板与薄件的画法可行性，`depth` 体量、透景与遮挡，`motion` 跟随中起跳、反冲和落脚的可见性，`feedback` 敌人预警、机关状态与交互反馈。写实际机位的依据与反例。
- `pending` 原样取本版同名门号到邻房的映射。按 `connected` 全部门号填 `seams`，每门分 `out` 从本房出和 `back` 从对房回，各填 `passage` 两侧实际通行截面、门线与锁定条件，`offset` 中心及两侧偏轴、界外拒绝与回退，`landing` 越线净空、实落与下一步可控动作，`readability` 过缝前后同尺度的踏面、井壁、远景参照与提示。另填 `trace` 实走日志路径。直入、碰撞投影和传送到站点均不能代替过门。没有对应门时填空对象。
- `art` 与各方向均填 `segment` 可复查时码和 `video` 同版跟随录像路径。允许引用主片与已封存日志，补片另存 mp4、webm 或 ogv。工具核对结构、身份、文件与版本。独审须核真实动作和画面，不能用空泛结论、单帧或测试计数代签。

只要发现必须挪动实体、缩减通行、遮掉读招或画假支撑才能成图，立即暂停相关制作，报 rework 并填 `conflict` 位置、冲突与证据定位。总监召集主创、工程和美术复盘。局部改源后两侧重走，换人复核，重大变更交用户。缺证先补，退回、失效或未通过时禁止总监签过、换房及登记批准。未制邻房本身不阻断本房审查。

## 硬职责举例

P07 需实测封闭两端、波间不解封、同波共同施压、固定镜头覆盖和切换。分别核对清场后的物理解封、主动确认写入胜利、写入前受阻和写入后实际通行。还要失败重试、已胜复访，核对复位范围和重复结算。报告条目示意如下。

```json
{"出口放行":{"segment":"东口，日志 1320 和 1520 步","notes":"清场后先试东口仍受阻，主动确认后再走才过缝。","evidence":"build/本轮/steps.csv"}}
```

专项退回交总监在原流程记 rework，重建后重新取证。改版不继承批准。正式美术派工前，须在全部通过并收到用户明确许可后用 `user` 登记新消息，再运行 `python3 tools/work_grey_gate.py "$group" art`。仅退出码 0 表示本版可派工。此命令只核验，不启动制作。

封闭战的镜头复核沿用[遭遇流程](flows/encounter.md)。看入场、贴边、换波与解封，比较普通倍率和战时倍率、门的实体外沿和画边。单屏战优先平移到位，保持角色尺寸，核对两侧是否还有无用留白。多屏战按实际需要复核跟随、遮挡和画外威胁，不套用单屏数值。
