# 风铃平原逐房施工

正式主线从标题页进入 v45。地图含 16 区、323 房、416 条连接；风铃平原规划 22 房。本轮新增十房已接入主线，关卡设计与美术质量仍待迭代。风铃平原 P01–P22 已登记为正式房，30 个实体门均有两侧落点。F01、F08、F16、G01、G05、M01、Z01 提供跨区接收；Z01 从 P12 入塔，现场检修和米拉的对话共同开放 P08 的镇下井。[地图版本锁](../../../../production/config/imported_world/current.lock.json) · [运行绑定](../../../../production/config/imported_world/bindings.json) · [十房初版整图与实录](https://clock-world-v29-review.zhipijun1996.chatgpt.site/v43-plains/) · [四房实录、公共宝箱与 P08 构图](https://clock-world-v29-review.zhipijun1996.chatgpt.site/v43-r4/) · [上版五房](https://clock-world-v29-review.zhipijun1996.chatgpt.site/v43-r3/) · [上一版七房](https://clock-world-v29-review.zhipijun1996.chatgpt.site/v43-r2/)

## 当前逐房状态

2026-12-09，用户在项目对话确认「p01到p08全是初版ok」。P01–P08 以现有房源收下初版，本轮逐房最终交付继续覆盖 P09–P22。v45 已接入 22 房，初版确认 8 房。P09–P22 中有 2 房已完成重做和实装验收，整房交付登记为 0/14。实机回归、局部复验和用户认可按各自范围记账。手机总页先展示全部房间的 Godot 全边界整图，按房展开已有实录。[手机整房图与状态](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/#room-status)

### 本轮局部修订与重做候选

P02、P03、P04、P06 分别改为渡架下检修岸、沟底承重岩肩、主路宽田埂、支撑木廊与回升岸，四房实装后复验相关接缝、奖励与重试。P09 修正上下井口装饰与 G01 收料门，P12 将塔脚和上部钟室整合为连续塔身；两房通过原正式动作回归并提供新版正常机位与运动片。[新版整房图](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/#room-status)

P10、P11、P13、P15、P17、P19、P22 以新布局单独送审。图纸、隔离候选和定向日志登记在各房现行设计记录。P13/P15、P17 已覆盖相关候选玩法反例和回程，屋脊组及 P19 的检查范围按各房记录。正式替换前确认各房新方案和仍需复走的动作。[七房重做草图](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/#rework-review)

[区域连接图](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/#region-map)房形、门位和资格从当前世界锁导出，导出器为 [plains_connection_map.py](../../../../tools/room_review/plains_connection_map.py)。

| 房间 | 名称 | 当前状态 | 已核范围 | 下一项 |
| --- | --- | --- | --- | --- |
| P01 | 风铃坡起点 | 初版已确认 | 起身拾枪、反冲登架、通往 P02 的低路。 | 初版确认已记录。 |
| P02 | 田埂反冲教学 | 初版已确认 | 量水台、渡架与通向 P16、P19 的支路。 | 初版确认已记录。 |
| P03 | 沟谷升坡 | 初版已确认 | 换风上攀、装车岸与壁攀回访。 | 初版确认已记录。 |
| P04 | 折返旧路 | 初版已确认 | 主路与桥下通往 P17 的暗路。 | 初版确认已记录。 |
| P05 | 林缘低口 | 初版已确认 | 高路接 P06，林缘低口接 F01。 | 初版确认已记录。 |
| P06 | 坡腰回升 | 初版已确认 | 粮秤登桥，接 P07、P10 与 F16。 | 初版确认已记录。 |
| P07 | 驿路交战段 | 初版已确认 | 封门两波战斗、清场奖赏与进镇。 | 初版确认已记录。 |
| P08 | 钟外小镇 | 初版已确认 | 米拉与钟塔调查剧情锁已接通，西驿充电和死亡复苏已实测。 | 初版确认已记录。 |
| P09 | 工城检修引道 | 重做实装已验 | 三段空中载台、俯冲敌人、G01 室内收料厅与回镇西闩，45 项实机检查通过。 | 独立首玩、当前美术确认与整房入账。 |
| P10 | 旧风车高台 | 实机回归已验 | 屋脊回路、容量收藏、回 P06 和钩索上 P22。 | 从 P11 屋脊来向做整房审核。 |
| P11 | 风铃上路 | 实机回归已验 | 屋脊侧风、高低路线与逆向过风口。 | 从 P12 及 P10 两端做整房审核。 |
| P12 | 钟心观景台 | 重做实装已验 | 西岸吊篮、南岩台双桥、Z01 塔底门；新开关及支架已定点复验，26 项实机检查通过。 | 当前版独立首玩、美术确认与整房入账。 |
| P13 | 壁缝回访路 | 局部联测已验 | 壁攀来向、旧货路遭遇、TG02 和两条分路。 | 从 P03 的壁攀回访实档审两条分路和回返。 |
| P14 | 旧货闸侧口 | 局部联测已验 | P13/G05 双向实走，工城侧过渡 Tile 专项 12 项通过。 | 以当前房源复审东口双向机位、壁攀资格和回路。 |
| P15 | 地穴石隙口 | 局部联测已验 | P13 下行、M01 菌光口往返与原路回升。 | 复核当前普通机位并补整房审核。 |
| P16 | 低坡藏物 | 实机回归已验 | P02 草径进出、生命收藏和宝箱。 | 从 P02 真实来向审核发现、领取和回返。 |
| P17 | 旧路支龛 | 实机回归已验 | P04 暗路进出、装备与本地宝箱。 | 从 P04 真实来向审隐路和取奖回程。 |
| P18 | 旧调律棚 | 专项实测已验 | 从 P21 实档领招、触控试射及过门；右下浮铃芽约两秒原位满血重凝。 | 用当前来源复核并更新逐房验收证据。 |
| P19 | 田渠侧沟 | 实机回归已验 | P02 下沟、巡虫、荆棘、回升及通往 P20。 | 审核 P02 下沟到 P20 的连续动作和重试。 |
| P20 | 旧田具窝 | 实机回归已验 | P19 跨门、齿轮领取、回跳和存档恢复。 | 与 P19 连续复查取奖、回井和结束点。 |
| P21 | 镇下旧风车院 | 专项实测已验 | 两阶段首战、45 币、东门进 P18；已登记西驿时战败回充电站，再入场首领重置。 | 用当前 d400 入场档复核首遇与战后路线，更新验收证据。 |
| P22 | 风车上层检修台 | 实机回归已验 | P10 钩索入场、牧风者、鞋簧、存档与战败恢复。 | 从 P10 回访档审整场及奖励兑现。 |

## 房间布局与路线

| 房间 | v45 实体边界（世界单位） | 首访判断、支路与回返 |
| --- | --- | --- |
| P01 | 2600 × 1375 | 起身、拾枪、反冲登架取五币。到东侧草肩先见田间巡虫，可下田平射收三币，也可跳上棚顶绕行。两路接 P02。 |
| P02 | 2750 × 1409.7655 | 悬铃教学后登量水台，驾渡架去东岸或半途下到 P19。低田要经过巡虫，西侧覆土草岸走近才显出通 P16 的井；向东从收口干渠的上下路去 P03。 |
| P03 | 1400 × 2850 | 装车岸换风上攀，哨兵守换风口。主路向西去 P04；寻宝者越池，依次经过落岸巡虫和高坡游兵，到右上草顶开原五币箱再回主路。下涧可过排栅或坐运料车。壁攀回访通 TG02 与 P13。 |
| P04 | 3450 × 1325 | 桥下草地靠近时显出一条井道。从井唇到 P17 沿两侧连续的土阶下降，返程仍能认出同一组踏面。主路保留了巡敌和折返取 TG01 的挑战。 |
| P05 | 1900 × 1425 | 东岔应对巡虫。高路射芽后用弹板接伸枝去 P06，低路可射响果引走守林虫进 F01。果棚向左下是游兵守的凹袋，最深处开独立四币箱，再跳回果棚；原六币箱仍在荆棘支沟。 |
| P06 | 2950 × 1700 | 从 P05 入装粮场，踩离合趁起运登盘，再用双秤盘换高差上东桥。回折是 35 币箱，向东过排水沟去 P07。壁攀可取 12 币并上 P10；有钩索可借西沟双挂去 F16。落沟可回升。 |
| P07 | 2300 × 1025 | 入驿院封门。第一波两只，第二波的西侧跃击体、东脚巡虫与高哨从不同方向施压。中央地面可直接穿行，也可借斜轨接近高哨。清场后领一次 35 币，东行去 P08。 |
| P08 | 2850 × 1750 | P07 清场后进西驿，往东是铃铺、可下穿的上廊及东街修配铺，下层为长桌院与旧院花阶。与米拉对话后可走北口，完成塔底调查再下南井。 |
| P09 | 1900 × 1500 | 从 P18 调律棚井口登三段空中载台，经俯冲敌人和露天货场，穿收料门进入 G01 室内厂厅。开西闩回小镇。 |
| P10 | 1400 × 3000 | 从背风屋顶到轴台取容量收藏，可落回 P06。有钩索后利用四环绕过检修井的断档，乘笼上至 P22。 |
| P11 | 3400 × 1175 | 走风铃屋脊，观察侧风，折入背风凹台取五币箱，再回到屋顶主路。 |
| P12 | 2075 × 2300 | 自 P08 借宽岩台反冲到双桥，自 P11 岩口下落后可召吊篮返程。东边刺后前坪接 Z01 塔底正面门。回访用壁攀登钟冠，二段跳配合反冲登悬架领取装备。 |
| P13 | 1750 × 2150 | 从 P03 东壁回到旧货路，过井唇和守路敌去 P14；乘吊斗下井可换至 P15，下岸可召斗返回。 |
| P14 | 1500 × 950 | 沿旧卸货台走到工城闸口。现行房源保留两级踏面与东闸，未放守闸敌；持壁攀资格可越门进入 G05 接收段。 |
| P15 | 1950 × 1000 | 从岩脊落入石隙，沿石舌绕向东，再折回下层菌光口进入 M01。可沿原层次跳回上岸。 |
| P16 | 1250 × 800 | 从 P02 草径落至土窝，沿原有干岸分别领取 HP01、打开四十币箱，再回井口。 |
| P17 | 1925 × 725 | 从 P04 草径进入旧路支龛，沿桥腹走到旅人安身的东台，领取 G02「无忧余音」。泥床的木箱开出七币，回程走同一草径。 |
| P18 | 1075 × 875 | 在调律棚工作台主动领招式，后廊瞄靶验证射线。沿四阶从顶口进 P09，也可回风车院。 |
| P19 | 1200 × 1150 | 从 P02 东井沿加深的入口下到巡虫干岸，向右下转入第二个遭遇区。跨过荆棘到 P20，失手可从干岸重试，回程经水平错台上井。 |
| P20 | 1125 × 675 | 从 P19 入旧田具窝，沿渠肩到水轮旁主动领取 TG03，回到上层井板。 |
| P21 | 2000 × 725 | 从前庭观察停放的巡航机。进院双闸落下，用低台避波、读滚冲，击中车顶主铃。胜后确认 45 币再出东门。 |
| P22 | 3000 × 1700 | 从 P10 钩索门到检修台，沿阶至挑战点。读牧风者的风场、投射与荆棘，胜后在场内单独领取逐风鞋簧。 |

P21、P22 的两道闸与战场现在收进普通倍率的一屏，门外的前庭和休息点继续使用跟随镜头。[双首领当前整图与实录](https://clock-windchime-plains-v43.zhipijun1996.chatgpt.site/boss-camera/) · [风车院实装与镜头](../../../../art/rooms/P21/README.md)

## P08 钟外小镇

西驿、铃铺与东侧精密台沿同一条上街布置。市厅下方是供居民归来相聚的长桌院。玩家可从木廊下穿入院，再从侧阶回街。首次可读路牌、敲站钟，进西驿通过充电站回血、装配，也可进铃铺找米拉听镇上的近况并购买工具。两个室内都能从原门回街，在世界地图上属于 P08。上站升降廊读取镇到达资格。旧院南井另核 Z01 的检修记录。东闩由 P09 一侧开启。P09 的内闩、P12 的观景升降笼和 P21 的镇侧前庭分别接三处门。[灯市房源与实走范围](../../../../art/rooms/P08/README.md)

## 沿玩家路线接续风铃平原

以下按玩家首次可达的阶段整理。玩家可以在岔口直接走主路，也可以先探索再折返。每次进入下一间房，重新读取锁包中该房及对门的资格、布局与奖励。

| 来向与阶段 | 玩家在该段做什么 |
| --- | --- |
| 出生地至小镇 | P01–P04 建立反冲、恢复和观察支路的习惯。在 P05 记住森林前庭和镇路方向。在 P06 借粮秤登桥，从东侧镇口进入 P07。穿过 P07 的封闭连战场，清场并确认胜利后通往 P08 小镇。 |
| 起步路旁的短支程 | P02 的草径到 P16 取生命收藏、开箱拾币，另一道田渠经 P19 到 P20 取齿轮。P04 从桥侧的暗路到 P17 取装备。三条支路各自返回来处。 |
| 镇下与钟心 | 和米拉交谈后沿 P12 观景台进 Z01 检查钟心。回 P08 下到 P21 迎战巡航机。胜后东行 P18 领取并练习招式，再经 P09 外城门进入 G01。P09 的西闩可回小镇。 |
| 首访可选的屋顶远足 | 从 P08 外阶登 P12，沿 P11 背风屋顶到 P10 取容量收藏，回落至 P06。后续壁攀能从 P06 直接登回肩台；持钩索还可从 P10 经 d595 上到 P22，挑战牧风者、主动领取逐风鞋簧，再回到风车。P12 的高处收藏另按能力阶段开放。 |
| 带能力重访 | 壁攀回 P03 东壁取 TG02，沿 P13 分向 P14 的工城旧货闸或 P15 的地穴入口。有钩索时 P06 衔接 F16；从 F08 开闩后可回 P01。 |

P05 和 P06 共用一条南北门线。P06 通往 P10 的 d014 是普通门，W 用于在房内抵达门台。西口 d224 通 F16，要求 H。

## 接续制作

后续施工按[普通房间制作的审看表](../../../bible/room_authoring.md#布局与构图)逐房推进。

## v43 的两次漏审

- P04 首稿的早跳录像只验证了普通跳落沟。初始枪从东桥唇起跳可直接落到西岸（房内 x=2579），桥轴抬起也能通行。该房删去桥轴。以后检验一件机关，先尝试玩家有理由选的最有利绕行。
- P02 的门表与领取测试通过时，整条隐藏井仍在远景漏出。P03 单点检查区域材质时也漏过了井底整片实心暗色。两类问题需要整图找异常，再用正常机位追到具体图层、实体或遮挡边界。
- P05 旧测试从作者指定的落点向正确门起跳，无法发现另一层西缘也像出口。审图先认出所有疑似出口，再打开门表核对。

第二次返工出在验收取样上。上一版 P01 只验证障碍打碎后碰撞消失，实际从旁边一跳就能去同一处。P05 只测了弹板必需的高度与三段回折，两种走法的敌情和收益没有进入送审片。P03 只截了两个风口与沟底木架；同房六处轮廓、整片暗色以及下半空间怎样游玩都遗漏了。P04 的四态图能看出草幕开合，却没核对井内每处可见踏面是谁画的。P07 的战斗回放能证明换轨避敌，无法替中央石块的选材作判断。以后收到局部反馈，回到原坐标、分离相关图层，沿相邻空间继续看；路线则要实走玩家考虑的另一选择。[逐房审看表](../../../bible/room_authoring.md#布局与构图)

v27 的房间与原验收记录可按[冻结提交](https://github.com/zhipijun1996/gunman-rush/tree/24e5957206d3e966e7c7a9e98ce4982fb28c2a8b)复现；该次 P02 的认可属于当时版本。根工程里的旧平原 demo 另有[归档入口](../plains_bible_v2_01/scope.md)。

## 逐房生产入口

本轮以 `1cd6605e5d6af048b95902b09c9eaa30b658c636` 的 main 为起点。正式引擎是工具链锁定的 `4.7.2.stable.custom_build.gunman_sd1.ed1daf0bf`；世界锁指向 `world-room-model-43`，本次抽查房源的横纵比例为 500/500。规则、技能、对象索引、房间记录和检查入口随源码。现有世界、奖励、角色物理和怪物合同照现行来源使用。正式游戏改动限于房间告示对键盘显示现有 Esc 收起操作。经用户确认试作的 P14 高台哨兵走独立试验入口。

| 来源 | 负责内容 | 消费者 |
| --- | --- | --- |
| [锁包](../../../../production/config/imported_world/current.lock.json) · [运行绑定](../../../../production/config/imported_world/bindings.json) | 世界身份、接缝、来向资格、奖励身份；绑定决定正式房源或接收段 | [WorldContentCatalog](../../../../production/game/content/world_content_catalog.gd) · [WorldGameHost](../../../../production/rooms/world/world_game_host.gd) |
| [P01 房源](../../../../production/rooms/world/P01.json) · [P14 房源](../../../../production/rooms/world/P14.json) · [P15 房源](../../../../production/rooms/world/P15.json) | schema 3 实例、位置、相机和造景；房间文档中的物种与掉落档案绑定 | [房间解码](../../../../production/game/world/levels/world_room_document.gd) · [共享装配](../../../../production/game/world/elements/world_room_assembly.gd) · [普通房会话](../../../../production/rooms/ordinary_room_session.gd) |
| [Definition 与行为注册](../../../../production/config/world_elements/index.json) · [设计用途摘要](object_intent.tsv) · [公共机关目录](../../../data/world_objects.md) | 正式配置拥有参数、可用区域、模式、状态和端口；用途摘要组织可检索的选择，详细互动与证据仍由对象页维护 | [运行与机关目录](../../../../production/game/world/elements/world_element_catalog.gd) · [生产查询](../../../../tools/room_review/room_production.py) |
| [正式物种](../../../../production/game/enemies/enemy_behavior_registry.gd) · [工城设计认可](../regional_enemy_design/scope.md#当前认可记录) | 运行资源、脚本和世界物种映射；工城 12 条设计已审，未登记对应实现 | [怪物工厂](../../../../production/game/enemies/enemy_factory.gd) · [原生遭遇](../../../../production/game/content/world_native_boss.gd) |
| [区域材质](../../../../production/config/terrain_materials.json) · [视觉规范](../../../bible/visual_bible.md) | 区域注册、正常机位、层级可读性与造景来源 | [地形表现](../../../../production/game/presentation/world/terrain) · schema 3 造景与 [按房构图](../../../bible/room_authoring.md#构图与运动可读性) |
| [PlayerMotor](../../../../production/game/player/player_motor.gd) · [键鼠适配](../../../../production/game/platform/input/keyboard_mouse_adapter.gd) · [保存](../../../../production/game/platform/persistence/playable_world_save.gd) | 输入、位移、状态进入与保存。伤害、恢复与通行由普通房／世界主持有 | [普通房检查](../../../../tools/check_ordinary_rooms.py) · [当前绑定与掉落](../../../../tools/check_content_channel.py) |

```sh
python3 tools/setup_environment.py --engine-only
bash tools/godot.sh --headless --path production --import

python3 tools/room_review/room_production.py context P14 --stage design --intent '对照低位安全射线和高台交锋'
python3 tools/room_review/room_production.py catalog
python3 tools/room_review/room_production.py search '主动布置落点' --region windchime_plains
python3 tools/room_review/room_production.py detail 'platform.moving@motion_mode=follow_water'
python3 tools/room_review/room_production.py detail enemy.sentry
python3 tools/room_review/room_production.py usage
python3 tools/room_review/room_production.py check P14 --stage design

python3 tools/room_review/room_production.py play P01 --run-dir build/room-review-p01
```

用 `--kind enemy` 浏览物种；`detail` 接受 Definition、稳定物种 ID 和已有世界物种映射。使用 `--json` 保存完整条目及范围。引用空值表示缺少已核对资料。按区域筛的是正式运行许可；已定稿且未实现的物种标为设计候选。进入后续房间用由真实来向取得的存档 `play 房号 --run-dir 新目录 --save 存档路径`；存档由正式标题校验，不补能力。作者整图复核入口为 `bash tools/godot.sh --path production --script "$PWD/tools/room_review/production_overview.gd" -- P14 /绝对路径/P14.png`，需图形设备，首遇阶段不发送该整图。

房间阶段定义来自[统一制作方法](../../../bible/room_authoring.md#接续与阶段验收)。两个制作 skill 在新房设计共用草图，局部美术只恢复 `art` 所需内容。独立首遇读取[审核 skill](../../../../.agents/skills/godot-room-playtest-review/SKILL.md)和筛过的玩家输入；`compare` 用于首遇封存后。上下文打印仓库 skill 路径和文件哈希，账号同名安装版不自动参与本仓库路由。

阶段 `check` 以退出码阻断；检查当前来源指纹、可核对证据、必要认可、封存前后关系。每次 CI 的普通房作业导入 production 后自动核对覆盖、正式生效模式、已声明接受的阶段及其证据，并运行已有实机套件。直接调用游戏或编辑器时执行者仍应在提交前主动运行负责阶段的检查。发布与分支规则见[协作入口](../../cloud_production.md)。

### P09–P22 最终交付接续

当前从 main `74796d0` 接续，运行权威已升至 `world-room-model-45`。本轮实走 P08 → P12 → Z01 → P12 → P08 → P21 → P18 → P09 → G01。其它支路线沿既有工作线接续。[手机审核与逐房证据](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/)

- 主线用已发行的 P07 清场档继续，实走米拉对话、井口拒绝、进塔现场调查、返回 d400 放行、巡航机两阶段及 45 币主动领取。d401 保存的 P18 原生档继续领取并练习共鸣脉冲。d011 保存的 P09 档继续穿过 d220 往返 G01，并打开回镇闩。
- P21 的独立键鼠首遇从 3/5 血的同一来向误跳回镇，补试走落成功并读到抛铃。首遇跨房复活沿最近启用的休息处。用户确认休息处改为充电站。西驿实际充电、P21 战败复活、重新下院与首领重置的专项 21 项通过，西驿室内回归 48 项通过。首遇原件包含当时未在西驿充电回 P01 的记录。
- P14 以 [独立入口设计](../../../../art/rooms/backridge/P14-entrance.md) 实装侧向货廊与远处货桥。返程仍认得同一处暖灯和承载面。P13–P15 连续专项 49 项通过，d221 新造景已采集六个普通机位与往返实录。草沿与工城砖已按用户反馈登记并使用过渡 Tile，双向回归 12 项通过。工城 G05 只作为当前接收端。
- 其它支路完成当前专项技术回归，逐房设计、美术和首遇确认按路线排入审核，待全部门槛完成再登记整房交付。

从 v45 证据包的原生存档启动。P18 使用通过 P21 后生成的 d401 原生档。

```sh
python3 tools/room_review/room_production.py play P21 --run-dir build/plains-P21-play --save build/plains-v45/P21-d400.json
python3 tools/room_review/room_production.py play P18 --run-dir build/plains-P18-play --save build/plains-v45/P18-d401.json
python3 tools/room_review/room_production.py check P21 --stage delivery
```


### P18 旧调律棚交付接续

从 P21 胜利后经 d401 实走生成的存档出发，现行候选明确接近时的调律台用途、工作台待领取装置、领招时的设备操作提示、右下安全练习铃和未领招的屋顶门提示。保留四个上行木台与实际门资格。专项三路 49 项通过，浮铃芽击倒、重凝和再命中另 13 项通过，加跑 P09 钟心联通，41 项通过。[房间说明](../../../../art/rooms/P18/README.md) · [手机审核](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p18/)

下一房使用 P18 经 d011 实走生成的 P09 存档。

```sh
python3 tools/room_review/room_production.py play P09 --run-dir build/plains-P09-next --save build/plains-v45/P09-d011.json
```

### v45 跨区入口实机接通

P12 下部观景台新增 d246，基础动作可从岩台水平走入 Z01 塔脚，也可原门折返。P08 d400 同时读取米拉对话和塔底现场调查，拒绝时回井肩并显示路径。P21 东侧短阶接 P18。P09 缩短北侧空间，沿外城墙经过石拱门到 G01 首街，西闩在 P09 内侧首次操作。G01、Z01 施工到本次直接接收范围。桌面 Godot 触控验证了 60 个门端、P08 井锁前后、P21 战败回西驿、战后存档续到 P18、P09 双向进城及开闩。旧版存档回归 180 项通过。实机画面与录像在手机页等待审看。[塔底接缝](../../../../art/rooms/P12/tower-entry.md) · [P09 入城](../../../../art/rooms/P09/redesign.md) · [手机路线审核](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/#route-plan)

### P09 工城入口与 P12 塔底正式房源

P09 用经过中段俯冲怪、货场分岔和高处俯冲怪的三段载台组织左侧。P18 的两种实际井肩起跳都能落在正式接岸，失手回固定脚面后可再登。向右进 G01 的厂厅，向左从本房开闩回 P08。三向都用正式宿主和有怪房源实走。

P12 从 P08 的宽岩台反冲入双桥，从 P11 的高岸下落并用吊篮返回。东岸早跳触刺后回石岛并可再次过桥。d246 原成对世界接线改用正面门互动，双方有独立安全落点。从 Z01 调查再回 P08，验证镇下院条件和回路。壁攀及二段跳回访收藏实走通过。

[手机 P09](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p09/) · [手机 P12](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p12/) · [P09 复现入口](../../../../art/rooms/P09/redesign.md) · [P12 复现入口](../../../../art/rooms/P12/redesign.md)

从对应手机页下载正式入场档并保存到仓库外。以 P09 为例，运行下面两条命令，在标题页选择「继续游戏」。换 P12 时使用对应的房号、存档和新试玩目录。

```bash
python3 tools/room_review/room_production.py review prepare P09 --save /path/to/p09-arrival.json --run-dir build/review/P09
python3 tools/room_review/room_production.py review play --run-dir build/review/P09
```

### P12 西岸落差与塔前坪

整房送审草图将 P11 岩口改为直接下落与吊篮上返，把南口分为宽岩台和一次反冲。抬高 B 桥后，越过 TileSet 地刺即落到连续塔前坪。真实 Godot 截面已验证吊篮返程、桥端普通早跳受伤、反冲安全落地及去刺对照。正式来向、Z01 正面门及返程随白盒核对。[P12 设计与手机实录](../../../../art/rooms/P12/redesign.md)

### P09 逐边验门，P12 塔脚风道

P09 按无字整图与来向机位逐边盘点可能的出口。初审在底部读出两条可能下去的竖缝，封掉右侧假缝后，复核仅把左上镇闩、南边 P18 井口、右边 G01 门列为边缘出口，三者与 v45 的 d008、d011、d220 一致。左侧原主升降台拆除，从 P18 接收坐标经三座斜向载台连续实走至镇闩落脚面，另验中段及高处停位在有无俯冲怪时的伤害差异。

P12 删除下方连续小岩阶，以塔脚上升风道进入西岸。初审发现桥板像盖住竖向路线，缩短 A 桥并将同尺寸实体放入对照。真实输入下，提前出风落回接脚岩肩并能回到入口；升到西岸高度再射向右侧，身体反冲向左落稳。去掉气流时同一起跳达不到出风高程。缩短后的 A 也实测可由西岸跳上，并接到石岛。两房均为送审草图及验证截面；带怪整房首玩、返程及正式跨房在白盒确认。

### 上一版 P09 开敞空间与 P12 下部轮廓

P09 回镇支路从固定小阶改为两座固定悬台、一座斜行载台、俯冲怪和下方的连续接脚岸。右侧拆掉伸入室外的棚罩，厂墙亮枋压到后景，保持短检修台和封闭 G01 的入口。局部实机从固定台起跳，经移动台到镇门侧岸；上层同一停位在有俯冲怪时受伤，移除后无伤。完整带怪连续走法及门闩尚待正式房验证。

P12 用两片连续岩体与一条开敞登坡重新组织下部，三个岩肩直接从同一岩壁伸出。站到右下 P08 岩肩后按实机连跳，首版第二跳撞岩嘴，缩回凸部后四次都能在目标岩阶或西岸站稳。旧双桥的东岸荆棘对照复跑通过。南口跨房、镜头和原路下行仍是下一阶段的检查点。复现沿用下列 Godot 入口。

### P09 与 P12 整房草图的独立预审

草图先做整体轮廓和同尺度来向视图。另启无父对话历史的审看任务，只交无字整图或规定的来向窗口；先保存观察，再据此改稿。此处是静态预审，正式首遇仍从玩家可见的实机起点执行。

| 轮次 | 独立审看先看到的问题 | 处理 |
| --- | --- | --- |
| 初稿 | P09 进厂门像卷闸，井边强边线把视线引下去，低处橙形可能是杂物。P12 折桥像挡路柱，右岸干净落点难找。 | P09 重画开着的收料口和轨、墩、敌形，并增加来向与分岔窗。P12 显出换向轴与铃架的连接，加宽并照亮东岸落点。 |
| 无说明复核 | P12 能从桥读到荆棘后的亮落点，可以讨论草图。P09 下层与上岸角色像嵌进岩体，接收岸需要再排。 | P09 切开下入口，移开检修道末端，给升降台上岸留有站立净空。P12 补 P08 南来向的单角色窗口。 |
| 来向复核 | P09 的接收井与厂门已经可区分，升降台上岸仍过窄。P12 看到左侧上行，但正上与右侧岩块容易被当成起手。 | 加宽 P09 上岸停面并分别绘制活动车台、固定支撑。P12 朝向左侧并照亮第一个岩台，右墙上提。两处实跑时重点检验。 |

Godot 实际控制器在房间对应尺度的截面上检验两个反例。P12 从同一桥面位置，普通早跳在荆棘上失败并回西岸，向左射反冲后安全落地，只移除东岸荆棘则同一普通跳也能通过。P09 货车停近站时低位直跑被冲锋命中，移除冲锋怪后保持同样输入不会受伤。推车至远站会挡住同一低位的冲锋索敌，并可从车顶登到哨兵所在踏面。原型用分段定位和真实输入，未覆盖整房来向、首次体验和两端过门。草图认可仍由用户决定，待确认后做正式白盒。

```sh
bash tools/godot.sh --headless --path production --fixed-fps 60 --script "$PWD/tools/room_review/study_plains_pressure.gd"
```

[手机 P12](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p12/) · [手机 P09](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p09/)

实机对照仍可从 v45 同源档运行 P09。

```sh
python3 tools/room_review/room_production.py play P09 --run-dir build/plains-v45-P09-play --save build/plains-v45/P09-d011.json
```

### 基础工具接续

机关短索引按 75 个对象列出 144 条可查选择，含对象模式、预组与内部服务；整体共 103 个实质模式。怪物短索引列出 38 个可放置物种定义、2 个原生战场入口和 12 个已定稿、未注册的工城物种。索引以实际 Definition、物种注册、设计认可与现行用途摘要生成。已审范围、运行实现和验证入口分别显示，专项测试路径供合适范围复验。[机关入口](../../../data/world_objects.md) · [怪物入口](../../../data/enemies/regional_monsters.md)

```sh
python3 tools/room_review/room_production.py catalog --kind object
python3 tools/room_review/room_production.py catalog --kind enemy
python3 tools/room_review/room_production.py detail 'platform.moving@motion_mode=follow_water' --read-contract
python3 tools/room_review/room_production.py detail enemy.gc_disc_guard --read-contract
python3 tools/room_review/room_production.py check P14 --stage delivery
```

整房交付检查并列显示四个阶段的证据及阻断。P14 的草图核对通过和正常机位失败同时可见，整房交付退出 1。局部的 `check ROOM --stage art` 等入口继续只检查对应阶段。指纹纳入现行 PlayerMotor、房间组装、恢复、镜头和造景消费者；补入代码指纹时核对了原实测的运行源码与证据文件哈希。

首遇由制作方准备独立目录。P01 可从新档开始；其他房传实际来向存档 `--save`。启动时正式标题读取档案。首遇任务只获得生成的 `first-input.json`、可玩入口和独立审核 skill。收据关联首遇资料、原件哈希和固定构建；在缺收据、原件被改动或运行源码变化时，揭示命令退出 1。共享环境按独立会话和访问约定隔离作者资料。再次以 P01 正式新档实走待封存流程，独立审核者实际拾枪、读告示、试跳、用反冲登架并开箱。原件 SHA-256 为 `07f75799f6534088e2d24d88954676e2a0ae9c93a734f1c6301c467f0eb7854e`；揭示在收据保存后生成。未封存的会话和篡改原件的受控副本均被拒绝。

```sh
python3 tools/room_review/room_production.py review prepare P01 --run-dir build/room-review-p01
python3 tools/room_review/room_production.py review play --run-dir build/room-review-p01
python3 tools/room_review/room_production.py review seal /path/to/first-observation.md --run-dir build/room-review-p01
python3 tools/room_review/room_production.py review reveal --run-dir build/room-review-p01
```

### 样房接续

| 房间 | 产物与适用结果 | 下一步 |
| --- | --- | --- |
| P01 练习 | [现行记录](rooms/P01.json) · [同尺度草图](rooms/P01-sketch.svg) · [无字轮廓](rooms/P01-outline.svg)。首遇独立新档实际拾枪，只跳未登架，按游戏内告示向下射击落稳，开箱 0→5 币；揭示后独立复核从低路普通跳至 P02，未开枪、未开箱、5/5 血。首遇报告 SHA-256 `58d52a2e7a22f61dc708f0bb6aa6b449a4b980998cfc6069dab140b147ebdd2f`，封存后才给对照输入。当前版实际以 Esc 收起告示，朝上试射落回后再向下射击登架。新的人类首玩与西侧回访未验。 | 更开放的教学提示属于关键表达变更，保留为后续待比较思路。 |
| P14 资格过渡 | [现行记录](rooms/P14.json) · [有敌方案草图](rooms/P14-sketch.svg) · [现行无字轮廓](rooms/P14-outline.svg)。正式图形端回放 `freight` 与 `locked`，从 P13 来往 G05；缺 W 被拒并站回安全岸。最新正式房源没有守闸敌。经用户确认试作，临时版只添加高台站射哨兵。 | P14 美术补审失败，先处理东侧拱门割接和哨兵背景，再复查双向正常机位。候选玩法继续待审。 |
| P15 探索 | [现行记录](rooms/P15.json) · [同尺度草图](rooms/P15-sketch.svg) · [无字轮廓](rooms/P15-outline.svg)。`grotto` 以正式控制器从 P13 走东侧换层，过 M01 门，再按台阶回 P13。此段的判断是看见下一落点并认得回路。正常机位及同机位造景对照均已取样。 | 修改布景时保护下岸草沿和菌盖边缘；按 art 只复查受影响范围。 |

复验后岭的三段可分别运行 `bash tools/godot.sh --path production --fixed-fps 30 --script res://tests/plains_backridge.gd -- freight`、`-- locked` 或 `-- grotto`，需要图形设备。脚本预置路线合法旗标以校验指定来向与反例，随后通行动作由正式触控接口产生。它们是知情技术回放。用户设备触感、音效和首次发现另行观察。

使用量以 authored 房源实例为单位，将预组组实例与展开成员分别报告。动作概要缺失的房间在 `usage` 输出中列明。P14 与 P15 都用观察落脚、普通跳跃和过门，P14 的双岸高差与东闸检查集中在短货路，P15 的东折下探和返程是另一种观察节奏。是否有无效重复需要沿 P13 两个分支的连续机位审看，不能仅用交集或次数判断。单房 AI 互动、基线反例、键盘界面差异和两种职责的回放提供对应条件下的局部证据，样房体验整体改善与批量生产依据待真实玩家和后续房间检验。


### P14 试作与验收记录

试作获用户明确选择「试做高台哨兵，送审实机对照」。作为工作线的可重现候选，[试作入口](../../../../production/tests/p14_sentry_trial.gd) 使用正式 P14、固定当前基线房源哈希、实际哨兵 Definition 与其既有掉落绑定，经普通房解码、装配和角色输入运行。实例为 `p14_trial_high_sentry`，坐标 (1280,502)。P14 正式房源使用下节的货闸造景，正式采用哨兵属于独立审查点。

```sh
bash tools/godot.sh --path production --script res://tests/p14_sentry_trial.gd -- manual
bash tools/godot.sh --path production --script res://tests/p14_sentry_trial.gd -- manual reverse
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/p14_sentry_trial.gd -- candidate
```

试验从持枪与 W 的 P03 合法回访状态布置接收岸，随后用正式输入。可分别传 `baseline`、`candidate`、`reverse` 和 `bypass` 重跑。基线 6 项、候选 13 项、逆向 4 项、未射击绕行 6 项通过。低台约 x=942、979 直接开枪均未击倒哨兵；升到高岸约 x=1192 后，正式哨兵进入攻击循环，可用同一枪击倒。反冲落回中台后再次登高，原 W 门可通。未开火可通过，实测损失一点生命。逆向看得到活哨兵且可无伤退回；本次截图触控标记及传送带饰件在哨兵脚边与身后，后续应审看预警在该构图的辨识。该对照支持本段战术取舍，具体的首遇理解、最优打法、真人体验和设备表现仍待试玩。

### P14 正常机位补审

以 G05 接收岸实际越过 d221，在 P14 东岸角色约 (1471,500)、镜头约 (1100,460) 取同机位图。完整画面右侧的岩顶、拱柱与竖直石壁之间有明显断边；只隐藏 `FreightArch` 后这段硬切消失，草沿、台阶和门标仍在。旧版的 `freight_arch.webp` 来自 [P17 拱门切片与蒙版](../../../../art/rooms/backridge/bake.py)。关闭传动带装饰可单独观察哨兵轮廓，拱门断边仍能看到。旧图的美术正常机位项判为失败。现行候选更换了该层，实机重拍入口与过门。G05 当前依旧是接收段，曾通过的检查覆盖门线与实际通行。

试作的运行检查用于验证在原有地形上增加单发哨兵后的射位与绕行。正式 P14 采用新货廊美术，地形和相机沿用基线。传动带是静态景物。P14 通过的 design 项只校验草图与来源，未产生整房美术通过或正式采用结论。

### 无历史接续与门槛

独立任务仅给 AGENTS、P14 design 和 P15 art 的目标。P14 实际展开单发哨兵、核对资源；P15 沿阶段路由查看镜头、实体与区域素材，重跑正式 `grotto` 17 项并审看六个正常机位。该次独立执行在高台试作确认之前，其 P14 建议按当时状态记录。本轮随后把 art 上下文改为读取指定房源与相邻门；无须启动 Godot 或打开完整用途索引。内部计算证据哈希仍读取相关 Definition 和行为文件。独立跟踪中 P15 art 成功打开的仓库文件从 1,207 个降为 33 个，上下文从 7,744 B 降至 7,010 B；此后合并了上下文内部的重复指纹读取。记录的实际路径、版本、命令和字节口径随交付证据。

使用量核对覆盖 22 个 authored 房源和 280 个展开实例；其中配重双台按一个预组来源单独计数。正式载台解析到驾驶 1、呼叫 5、循环 3。现有结构化动作摘要为 P01、P13、P14、P15，其他 18 房语义待首次接续时恢复。P13 的两个分支共享观察落点与越门，实际一侧是带资格的高岸换位，另一侧是层间回折与入穴观察。

本轮零散画面、回放、原始观察及运行日志置于交付证据包。包内 `build/room-production/` 可在对应检出恢复局部证据文件；没有包时按入口复拍并更新本地证据哈希。仓库存放含现行草图的记录，已声明接受的 design 阶段由 CI 校验。对 P14 验证副本移除草图并改指纹，交付命令退出 1；恢复副本再验退出 0。P15 的当前低风险美术换层无需追加独立死亡重试，也不因此豁免其他阶段必需项。
