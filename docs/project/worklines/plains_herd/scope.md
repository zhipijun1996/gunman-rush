# 风铃平原 P11 · 与角兽同行

[金币复测](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g3/#film) · [整房全景](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g3/#map) · [g2 复测](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g2/) · [g1 录像](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/) · [二创与裁决](../plains_repick/scope.md)

用户已确认 g3 金币灰盒并授权[单房正式美术](art.md)。接任总监承接 06 二创、区域方向和动作实测。制作在独立 Godot 房间运行，使用正式角色、枪、反冲、受伤、表现与音效。两个边界对应固定世界接口，实走到离房判定为止。未切换到相邻房间，不写正式存档。钱包与领取凭据只在本次进程内记忆。角兽和鸟为灰盒试作，尚未登记正式物种。

## g3 同行送币

本版采用[房间奖励规范](../../rewards.md)。此前版本的金晶已经移除。中段角兽携带一枚面值 5 的金币。金币的价值与外观使用正式掉落和渲染共用的面额常量。保持原有路线、实际承载累计半秒和飞行一秒的规则。普通同行路线第 424 步放飞，第 484 步到架，第 514 步实际接触后余额从 0 变为 5。到架、飞过和只敲铃均不记收入。

隔离的 WorldServices 账本保留稳定来源 `p11:herd`，经正式候选交易取走掉落并记入余额。不写正式存档。原路线、绕取、29 与 30 步对照、补乘、重试和死亡重进均按 `coin_claimed`、`gold` 与 `coin` 事件检查。返程录制用 `claimed=1` 建立已经领取的账本。接入正式世界前需核对锁包经济、稳定来源、存档回读与重复结算。当版整程、首遇、独审、总监裁决和用户许可见 [g3 交接凭据](g3.zip)。

## g1 人工反馈与后续美术关注点

本轮反馈没有授权正式美术。以下要求只适用于 P11。

- **取晶要靠同行。** 通行仍可走草洼。初访从两侧进入，都要让中段驮兽载着玩家走过一段，再由玩家自己择机跳上晾架。单靠跳跃加反冲、只敲铃、在别处踩过兽背，都不能代替这一程。优先用可见的空间距离表达，保留离背腾空取晶的自由。改动地形、武器、受击或运动参数后，复查两岸和下层能否抄近路。
- **角兽造型及变身。** 用户对当前造型不满意。后续按《晨潮》实际镜头审看待机、冲角、收角、展开、承重和收回的连续动作。前后认得出同一头兽，支撑面与躯体有结构联系。首遇曾把青色翼面看成血条，需重新验证。
- **开关、危险、平台。** 无说明、无声音时，玩家能从轮廓和动作分出哪里可打、哪里会受伤、哪里能站，看得出击中后的状态切换。按一个实际镜头检查三者并存时的辨识度，保留设计者对造型、色彩与特效的选择。后续另派首遇和视觉独审。

## g2 历史送晶专项复测

g1 的五条通行用例全部通过时，仍有四条输入能绕过同行取晶。左右入口都可以借上层短板起跳，右岸可用地枪接边缘跳与空中斜射，也可以只踩一帧前翼就跳离。单调短板高度无法覆盖后两种走法。

按总监复裁保留地形。架上起初只有空托。金晶夹在草捆里，玩家随中段驮兽滑行累计 30 个物理步（0.5 秒）后，金晶随风飞到托上。计时仅含实际站稳滑行的部分，腾空暂停，落回续算。没送成可等角兽收翼、离开候乘处再试。送达但没捡则留架。触碰后只领一次。上述过程限本次房间，已领取状态沿用本次进程。

复测结果如下。

- `check_reach.py` 的四条旧输入在 g1 分别于第 542、462、435、462 步取晶。在 g2 仍然能抵达原领取处，站满最后 90 步均无晶。
- `check_cargo.py` 的 29 步与 30 步样本都落在同一个托架上，只有后者送达。另测中断后续乘，及同房失败后重试领取。普通同行回放第 424 步放飞、484 步入托、513 步触晶，草洼仍可直通。
- 专项独审确认只靠跳跃加反冲不能取得金晶，同时保留一项分歧。站在滑行兽背上持续向右走，抵消兽向左的速度，角色留在原地也能送晶。若要求角色产生净位移，这项未通过。总监采用实际承载为准，认可反向走位。可用 `ride.json` 保留到第 311 步，换入 `[[349,0],[360,-1,true],[390,-1],[394,1],[425,-1,true],[457,-1,true,2,1],[501,0]]` 观察第 494 步。
- 抽帧首看者先想躲开，到骑上才认出能乘坐，看到黄菱形被取走，仍不清楚用途。后续要在真实连续镜头检查变身、触发与承载可读性。当前只有领取反馈和本进程内记忆，未接正式经济。

本次为灰盒定向复测，g1 的封存和通过记录仅供旧版追溯，不能给 g2 签发美术许可。下一步仍需复核当版首遇、视觉可读性和整程体验，完成当版独审、裁决与人工确认。

## g3 审看

手机页由同一版的三次独立输入回放组成。整图使用同场景单独全景机位，开场无 HUD。普通镜头 800×450，固定每秒 60 个物理步，原声 48 kHz，H.264 与 AAC。单片支持拖动和全屏。

| 合片起点 | 单片 | 想观察的时刻 |
| --- | --- | --- |
| 0 秒 | [同行](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g3/together.mp4) | 回枪收角后能否看懂背翼，看到梳齿时还有多少时间，卸草后能否认出原来的驮兽 |
| 14.87 秒 | [草洼](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g3/hollow.mp4) | 下落时能否看清短板与下一只兽，跳过红角还要应对什么 |
| 28.85 秒 | [返程](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g3/return.mp4) | 从已领金币的状态出发，先处理鸟再敲铃，为什么愿意追上驮兽 |

## g1 历史实测与取舍

同一头驮兽在同行段的第 393 步接人，第 499 步卸草。玩家第 513 步取得金晶，第 565 步和 619 步又两次落回它的背。不同起跳输入的成功样本跨度约 0.58 秒。延迟起跳会撞梳齿，实际按键复核中首撞后补跳仍可拿晶、避鸟上岸。下层必须落地才会惊动沟底兽。返程借背比这次对照的徒步走法早 31 步登坡，另有短板和反冲可选。

最初人物跑速与兽速叠加，持续按左刚登背就会冲出。总监采用前翼同速。满速向左至前翼后不再叠加平台速度，仍可主动跳离、反冲或掉头走出尾部。低幅度模拟摇杆未覆盖。上路优势能否让已领晶的玩家多次主动回来，仍待真人体验。

## g3 历史复跑

以下操作在 g3 对应提交 `6040de93c` 下进行。现行美术版录制与核验见 [art.md](art.md)。

在当前提交的仓库根目录，准备锁定的 Godot 和已导入的 production 资源。Linux 需有 /dev/shm。默认使用云端锁定路径，其他环境通过 GODOT 指向同版可执行文件。

```sh
bash tools/p11_herd/run.sh
python3 tools/p11_herd/check_routes.py
python3 tools/p11_herd/check_reach.py
python3 tools/p11_herd/check_cargo.py
bash tools/p11_herd/test_controls.sh
```

A、D 或左右键移动，空格长按跳高，松开鼠标左键射击。R 重进，1、2 分别从左、右进入，死亡或出门后按回车。触屏操作与实体手机性能未测。验收脚本覆盖三条录制路线、射击跳变体及持续按左。match 输入额外带 sync=0 可对照改动前的前翼行为。

录制需 Xvfb、FFmpeg、Python 的 numpy 和 Pillow，选用全新批次目录。交付脚本额外用 Node 核对交互逻辑。运行后通过检查再更新独立私有站点的 dist/herd-g3。

```sh
bash tools/p11_herd/record.sh take3
python3 tools/p11_delivery/pack.py /dev/shm/herd/film/take3/media /dev/shm/herd/release3/dist/herd-g3
python3 tools/p11_delivery/verify.py /dev/shm/herd/release3/dist/herd-g3
```

## g1 交接与恢复

本次 g1 的画面、玩法、独立质量主审与接任总监均通过灰盒阶段。首遇者从右口自行排按键，最初把青色翼面认成了血条，试跳站上去后想试第二头。首遇只到第一道坎。主审另排输入，东口经晾架至西口共 836 个连续物理步，并试走上下路、掉队与回程。录像抽帧、引擎按键复演与玩家实时手感分开记录，尚无真人试玩结论。g1 当时为 user=hold，art=blocked。

[本批凭据](receipt.zip)保存制作依据、采集构建快照、时间线、按键试验、初读和独审。手机视频与全景单独保管。指纹为 `63650c78068602b68999072c6df99d4016a97e9f3aa3f2110f3cb77df4843bfc`。在相同提交、无对应 build 目录的干净副本恢复，SITE 指向本次手机站点源版本 `61044970188fe7cc37f5019183cec6eea6e8ebd6` 的检出根目录。也可登录原账号，在手机页取[同行原片](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/together.mp4)与[全景原图](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/panorama.png)两份原文件放在同一位置。审查指纹绑定的是这段主程录像，三段合片另有独立摘要。

```sh
for folder in p11-panel p11-repick study-quill p11-herd; do test ! -e "build/$folder" || exit 1; done
unzip -n docs/project/worklines/plains_panel/review.zip
unzip -n docs/project/worklines/plains_repick/review.zip
unzip -n docs/project/worklines/plains_herd/receipt.zip
cp "$SITE/dist/herd/together.mp4" "$SITE/dist/herd/panorama.png" build/p11-herd/g1/
python3 tools/work_spatial.py build/p11-herd/group status
python3 tools/work_grey_gate.py build/p11-herd/group status
```

若用户提出修改，保留该组和本次反馈，按最早受影响点重审。正式制作须先获当版明确许可，再做系统整合独审。
