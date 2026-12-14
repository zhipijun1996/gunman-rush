# P09 正式房源独立首遇原始记录

2026-12-06 UTC。截图按文件名序号排列，序号是观察顺序。

## 输入与环境

- 首遇只读 `first-input.json` 和 `godot-room-playtest-review` 的首遇规则。通过生产入口 `python3 tools/room_review/room_production.py review play --run-dir /workspace/shared/p09-formal-blind` 启动。试玩结束前未见源码、设计目标、地图、路线、房间旧录像、草图或测试。
- 输入标识为 `world-room-model-45`，提交 `7ef16440ed17da94946529de222902c9780e5647`，生产树 `6fe3cf60de492c8902e00b851deeaa8484c96633`，工具链 SHA-256 `9a5e8ae804bea1c742b03bb6cc5b01e006bab768d5146b6748ba104e1049278e`。启动日志显示 Godot `4.7.2.stable.custom_build.gunman_sd1.ed1daf0bf`。
- 在独立 Xvfb `:145` 的 1280×720 正常游戏镜头，使用 xdotool 发键鼠输入，ImageMagick `import` 保存画面。读的是独立继续档，输入标明来向 `d011`、能力列表为空、已有枪械、5 HP。标题的鼠标点击尝试未切换，随后 Down、Return 选择「继续游戏」。进入时左下为「风铃平原 · 工城检修引道」，HUD 为 5/5、共鸣 0/100、金币 0。截图 `independent-01-title.png`、`independent-03-continue.png`。
- A/D、Space 和鼠标左键均有实机反馈。起初只把 (W) 当作互动键，最后借游戏内操作说明确认站稳按住 W 可以向上看，以及左键按住瞄准、松开开火。操作说明后做了一次独立的空中射击复核。截图 `independent-04-move-jump.png`、`independent-10-jump-high-held.png`、`independent-28-controls-open.png`、`independent-30-recoil-frame.png`。

## 实机经过

1. **进场，先看右侧的草台。** 初始站在底部右半的细平台。我先看到贴右壁的较低草台、中央木横梁、左上草岛和空中的细金边台，理解为可以逐级往上。右侧草台的暗色岩体和绿边轮廓明确。往右走顶到它的侧壁，连跳第一次没上去。另一次松开方向原地跳，看到了确实能跳到木梁下方。调整为离墙有一点距离时按住 Space、再向右，落上右侧草台，后面也复现了一次。截图 `independent-03-continue.png`、`independent-05-jump-test.png`、`independent-10-jump-high-held.png`、`independent-12-first-ledge.png`、`independent-18-right-ledge-return.png`。
2. **底部缝隙，会落回旧调律棚。** 试向左走近木架，我以为画面上木柱脚边仍接着细台。踩空后看到「风铃平原 · 旧调律棚」和钟楼顶部，HUD 仍为 5/5。在钟楼顶按 Space，出现短暂黑屏，随后正常回到「工城检修引道」的初始平台。走出细台就可能离开房间是这次尝试才确认的。截图 `independent-06-left.png`、`independent-07-after-fall.png`、`independent-09-back-in.png`。
3. **细平台是可乘的，时间点比初看重要。** 在右侧草台站定，先以为能照着细台当时的位置直接跳。跃起时它已经移向左上，落回原处。随后在同一区域试几次，等它回到较低位置跳上去，停手后能随平台移动，镜头随之抬高。亮色天幕后仍看得见金边，停手多看一轮才能理解它同时有横向和纵向位移。我第一次乘上时只顾着看左上草岛，未抓准起跳时机。向左转跳偏低，经过木横梁上方，最后落回最下层细台。此前从进场看，粗木横梁曾像中间可落的一层，我这次没能站到梁上。截图 `independent-13-right-platform-apex.png`、`independent-14-platform-rhythm.png`、`independent-15-platform-ride.png`、`independent-16-left-transfer.png`、`independent-17-after-transfer.png`。
4. **飞虫在转跳高度成了近处威胁。** 刚进场时左上已有一只翅膀明显的飞虫，贴边时会部分出镜或与左上 HUD 重叠。在入口和较低草台等待时没丢血。回到细平台，试向左跳并向下放枪时，虫和角色已处于接近高度，HUD 从 5/5 到 4/5，角色回到细平台。再尝试转跳中朝虫的方向瞄准，掉到 3/5 并落在最下层左侧细台。两次掉血发生于接近飞虫和转换落点的过程。离散截图未辨清预警和瞬间接触，也没确认是否命中飞虫。上方急着看虫时，我没能落上左上草岛。截图 `independent-05-jump-test.png`、`independent-12-first-ledge.png`、`independent-20-left-shot-try.png`、`independent-21-after-hit.png`、`independent-22-fire-frame.png`、`independent-22-aim-at-fly.png`。
5. **复习操作后再次验证。** 暂停里的键鼠说明说站稳按方向可以观望、按住 Space 可调跳高、按住左键瞄准并松开射击，空中朝下可借反冲抬升。回到右草台按住 W，镜头上抬，站着即可看到更多上方空间、飞虫与另一条细台。接着只按跳跃，在空中朝右下按住并松开左键，青色瞄准线定向，角色升高并短暂出现金圈和金色画面边缘。没有按水平键，落地比起跳稍偏左，HP 仍是 3/5。这个复验确认了实机射击与反冲反馈。最后在右草台用 Esc 暂停。截图 `independent-28-controls-open.png`、`independent-29-up-look-held.png`、`independent-30-recoil-frame.png`、`independent-30-recoil-result.png`、`independent-31-finish-paused.png`。

## 覆盖和限制

实机覆盖入口、入口下落及回返、右侧第一草台、首块移动台和向左上转跳的尝试。远处看到了左上草岛、较高的细台和右上岩台的一角。未落到这几处，未通过房间，未确认出口、奖励、飞虫击杀、死亡重试或其他来向。最后使用了游戏内暂停与操作说明，未打开地图。

记录来自键鼠输入和输入前后的正常镜头单帧，截图间存在取图和查看延迟。没有连续画面或音频证据，对飞虫攻击预警、精确判定帧、空中枪口闪光和命中保留未确认。完成状态为 3/5 HP、共鸣 0/100、金币 0，暂停于房间右侧第一草台。
