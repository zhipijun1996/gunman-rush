# 长期知识与区域交接

[索引](index.json)只保存现行知识的精简摘要和来源。数值、房间事实及用户的具体授权仍由原文件持有。父议题进度归[任务表](../tasks.md)。主调度只转交已筛选的结果，文件路径和来源哈希用于溯源，阅读原件需另列入派工包。独立审稿不读总索引。

在仓库根目录执行。

```bash
python3 tools/work_knowledge.py check
python3 tools/work_knowledge.py select region_director resume --region P
python3 tools/work_knowledge.py select ideation ideation --region P
python3 tools/work_knowledge.py select environment merge --region P
python3 tools/work_knowledge.py select director selection --region P
python3 tools/work_knowledge.py select region_review first --region P
python3 tools/work_knowledge.py select blind blind --region P
```

| 分类 | 来源和范围 |
| --- | --- |
| identity | [游戏身份](../../bible/game_design.md) |
| engineering | 正式工程角色和镜头配置。具体物理事实由制作工具另取 |
| world | [锁包和房源绑定](../../data/world/README.md)。门和能力按本房查询 |
| visual | 指定区、指定房号的用户认可记录。按 approval_index 取原话范围。P14 跨区货闸只获方向认可，不能当成整区母版 |
| experience | 原房间记录的体验摘要或区域总监签下的交接。记录已用体验、未兑现线索、下次关键取舍和还需验证的判断 |
| lesson | 限定条件的经验，须有专业负责人确认及可追溯的证据 |

常规查询阶段为 `ideation`、`merge`、`production`、`review`、`resume`。另有 `selection`、`first`、`blind` 三个隔离阶段，所有角色都返回空列表。查询 ideation 阶段或角色最多获得身份及工程事实。盲审和主调度的返回始终为空。区域用锁包区号，如 P，缺省只含全局条目。区域总监换会话时读取本区获派的当前交接和授权。手动查旧记录须有明确的追溯任务。平原队列按[总监分工](../dispatch.md#总监分工与区域独审)单独绑定 M8，不自动附旧房经历和视觉案例。默认只展开最近四项经历、两项视觉范围及两项经验，更早的内容按具体疑问单独调取。

单房首稿和初选总监只接收[匿名流程](../dispatch.md#整房与美术)中各自的专用包。索引查询不用于补发先验，禁附原始房档、旧知识、旧问题和案例。即使已认可的实景也只能在合流后按范围对照画法。M8.4R 的宏观提案、逐房定位与动态观察分开维护，按[工作线](../worklines/plains_m8/scope.md)恢复。旧候选档不进索引，不作默认交接。

## 按专业投放经验

`lesson` 可以用可选的 `routes` 指定角色与阶段，例如 `{"environment":["production"],"art_review":["review"]}`。有此字段时仅交给列出的组合，curator 保留维护权限。沿用默认经验受众的条目可省略字段。显式受众限默认经验角色及 art、environment、animation。不得开通首轮构思、首遇或主调度。区域和来源校验仍然生效，先过滤再占两条经验的名额。空表、未知角色、重复或无效阶段均报错并排除该条。

以风铃平原为例，制作时环境作者只拿动态辨识方法，工程接收同版对照方法。区域经历单列，保留用户实际认可的阶段。首遇的媒体和问题中不附方法或结论。重查可运行 `python3 -m unittest discover -s tests -p 'test_dawn_knowledge.py'`。

## 变更与复核

1. 知识管理角色按[维护流程](../flows/curator.md)在同一 PR 中提出 `candidate`，引用仓库内真实材料。用 `sha256sum 文件路径` 计算 source 的 SHA-256。每个 id 唯一，topic 标明讨论对象，适用区域重叠的现行同类条目不能重复主题或摘要。单条不超过 200 字。
2. 已核实的工程与游戏身份取 `by=canonical`，已有房间记录摘要取 `by=record`，逐字绑定已接受的设计目标和阶段。用户认可只能来自实际用户记录，`by=user` 只适用于本房认可的原范围。专业判断、通过测试、总监选稿均无权代签。索引校验不能验证人的身份，合并前由负责人核对原始证据。
3. 新的区域决策用 `by=region_director`，旧版已签交接保留 `by=director` 及原始证据。经验由相关专业负责人确认，在来源文档的证据段单列一行 `确认 条目ID 角色ID 摘要原文`。复核来源版本与适用范围后转为 `current`，把最新条目排在末尾。变更总监时优先维护一个区域交接主题，复用该行并替换过期内容。
4. 被替代或仅历史有效的资料转为 `retired`。候选和历史均不分发。内容哈希不符时查询会排除该条，check 会报告失败。先复核具体变化再更新摘要和指纹，禁止自动刷新。用相关角色与盲审查询分别验证，最后检查索引和单元测试。

## 区域创意与单房期待

[用户选择流程](../idea_selection.md)分三层取用。游戏身份与基础事实仍从上面的索引按角色查。区域层查 [平原现况](plains.json)，只收有范围、有证据的保留项与用户决定。房间层按房号看已有期待和进度，具体委托在该批内部，不能推到全区。来源冲突以最新明确范围为准，未决留空。

- 调度、区域总监与知识管理用 `python3 tools/work_market.py status` 或 `room P02`，只查所需字段。这里包含用户意见，严禁整份传给作者或独审。旧稿、作者映射、未选项只在专门复盘时读取。
- 收到本人回传后，用 `python3 tools/work_market.py preview 回传.txt` 预检批次与案名。只报编号时按当批还原，保留原话，有歧义先问。核对备注、范围和实际选择，知识管理在 choices 追加记录，source 标记出处，quote 存本人原话，fingerprint 用本批校验值，ballot 记核实后的对应选择单。未选的备注不能抹掉已有决定，变更须有明确依据。修改后重查 status。原始候选按批冻结，不能原地换号或改文案。
- “喜欢”进入已选创意，“有潜力”留作储备，其余不派发。仅正式验证后的规则走[已验通道](../region_creation.md)，不从选择单推断工程能力。新选择按已选创意起步，深化、独立场验证、正式入库、已应用分别需要相应版本的事实记录。调度另核本次许可。
- 新房内部 `expectation.json` 记录 room、quote、source、mode 与可选 ideas 键数组。mode 为 experience 时 focus.txt 只写匿名体验，明确自由授权用 free 并留空。已有关键职责仍需给出，不能用自由授权覆盖。无关的创意不查。按[单稿或三案](../concepts.md)派工，基础组合作者只用已有能力，开放作者可额外收到少量相关创意的规则与阶段，实际采用由作者决定。若某项是用户硬性指定，另核工程就绪与所有作者同等所需事实，再选合适的派工方式。

风铃平原首批 P-M11-1 已整体退回，原始清单与[否决依据](../worklines/plains_m11/decision.json)封存，重选须另获用户明确变更。P-M11-2 只送五项。编号不跨批继承。同号有歧义时核对批次或名称。仅把选中的单句基础反应 hook 送给房间作者。卡片中的两种用法只供选稿时判断深度，避免后续作者被固定场景牵引。

P-M11-2 的[选择单原件](../worklines/plains_m11/second/decision.json)按当批目录冻结。P-M11-3 开始时，上一批确认的机制以稳定键转入 kept，备选仅存 reserve，不移植旧数字编号。用[现行决定](../worklines/plains_m11/third/direction.md)替代改过的行为。惊跳蚱蜢用 hopper 同时表达区域机制与怪物身份。正式行为、形象和战斗数据另验。新旧批号、知识条目和实装编号不要混用。

## 跨区域机制备选

用户已暂停创作新机制。第三批五项与上批歇脚长腿鸟共六项，仅作备选。其他区域总监在有具体玩法需求时用 `python3 tools/work_market.py reserve` 查阅，输出可复用的行为、适用条件与风险，隐藏原地区的物种、物件名和场景。采用前重新考虑当地生态、玩家如何预判和已有机制节奏，按目标区域另行确认。首创与盲审不接收整份备选库。

后续每条明确的“有潜力”都在来源区 reserve 登记，保留稳定键、批次、案号、原名、出处、规则、适用条件与风险。用户改选时同步清理，换批前核对历史决定，保留原票。备选不算已选或已实装，也不自动派给房间。
