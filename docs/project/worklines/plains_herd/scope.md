# 风铃平原 P11 · 与角兽同行

[手机看整程](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/#film) · [整房全景](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/#map) · [二创与裁决](../plains_repick/scope.md)

本次接续总监 06 二创。用户只授权动态灰盒，正式美术待当版人工审核。旧总监会话不可用，接任者承接同版裁决、区域方向和动作实测。制作在独立 Godot 房间运行，使用正式角色、枪、反冲、受伤、表现与音效。两个边界对应固定世界接口，实走到离房判定为止。未切换到相邻房间，不写正式存档。金晶只在本次进程内记忆。角兽和鸟为灰盒试作，尚未登记正式物种。

## 审看

手机页由同一版的三次独立输入回放组成。整图使用同场景单独全景机位，开场无 HUD。普通镜头 800×450，固定每秒 60 个物理步，原声 48 kHz，H.264 与 AAC。单片支持拖动和全屏。

| 合片起点 | 单片 | 想观察的时刻 |
| --- | --- | --- |
| 0 秒 | [同行](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/together.mp4) | 回枪收角后能否看懂背翼，看到梳齿时还有多少时间，卸草后能否认出原来的驮兽 |
| 14.87 秒 | [草洼](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/hollow.mp4) | 下落时能否看清短板与下一只兽，跳过红角还要应对什么 |
| 28.85 秒 | [返程](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd/return.mp4) | 从已拿晶的状态出发，先处理鸟再敲铃，为什么愿意追上驮兽 |

## 实测与取舍

同一头驮兽在同行段的第 393 步接人，第 499 步卸草。玩家第 513 步取得金晶，第 565 步和 619 步又两次落回它的背。不同起跳输入的成功样本跨度约 0.58 秒。延迟起跳会撞梳齿，实际按键复核中首撞后补跳仍可拿晶、避鸟上岸。下层必须落地才会惊动沟底兽。返程借背比这次对照的徒步走法早 31 步登坡，另有短板和反冲可选。

最初人物跑速与兽速叠加，持续按左刚登背就会冲出。总监采用前翼同速。满速向左至前翼后不再叠加平台速度，仍可主动跳离、反冲或掉头走出尾部。低幅度模拟摇杆未覆盖。上路优势能否让已领晶的玩家多次主动回来，仍待真人体验。

## 复跑

在当前提交的仓库根目录，准备锁定的 Godot 和已导入的 production 资源。Linux 需有 /dev/shm。默认使用云端锁定路径，其他环境通过 GODOT 指向同版可执行文件。

```sh
bash tools/p11_herd/run.sh
python3 tools/p11_herd/check_routes.py
bash tools/p11_herd/test_controls.sh
```

A、D 或左右键移动，空格长按跳高，松开鼠标左键射击。R 重进，1、2 分别从左、右进入，死亡或出门后按回车。触屏操作与实体手机性能未测。验收脚本覆盖三条录制路线、射击跳变体及持续按左。match 输入额外带 sync=0 可对照改动前的前翼行为。

录制需 Xvfb、FFmpeg、Python 的 numpy 和 Pillow，选用全新批次目录。交付脚本额外用 Node 核对交互逻辑。运行后通过检查再更新独立私有站点的 dist/herd。

```sh
bash tools/p11_herd/record.sh take2
python3 tools/p11_delivery/pack.py /dev/shm/herd/film/take2/media /dev/shm/herd/release2/dist/herd
python3 tools/p11_delivery/verify.py /dev/shm/herd/release2/dist/herd
```

## 交接与恢复

本次 g1 的画面、玩法、独立质量主审与接任总监均通过灰盒阶段。首遇者从右口自行排按键，最初把青色翼面认成了血条，试跳站上去后想试第二头。首遇只到第一道坎。主审另排输入，东口经晾架至西口共 836 个连续物理步，并试走上下路、掉队与回程。录像抽帧、引擎按键复演与玩家实时手感分开记录，尚无真人试玩结论。当前 user=hold，art=blocked。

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
