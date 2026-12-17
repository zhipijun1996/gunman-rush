# 风铃平原 P11 · 区域重选

[手机整房对照](https://plains-fieldbook.zhipijun1996.chatgpt.site/repick/#compare) · [终审](https://plains-fieldbook.zhipijun1996.chatgpt.site/repick/#decision) · [上次六案评议](../plains_panel/scope.md)

用户认可总监的工作，认为金虫二创仍与当地气质不搭，要求另选一案。原总监沿用初读和顾问记录，搁置 04，在其余五案中选择 06（第三、四轮手机页的 02）。复评保留原编号，未重演盲读。旧轮次图文、退修结果与正式世界均不变。

总监将右侧钟塔观景地、左侧风车方向和开阔草场一并纳入推演。希望第一次听见身后有兽追来会躲，下一次却主动等它赶上。最接近的 05 首尾依赖上方刺区，06 更能保留天空和奔跑空间。原稿作者会话不可用，交给无历史的整房作者。仅给本人承接的图文、脱敏问题、角色入口、匿名首访和地方事实，另补跳跃反冲的实测结果。未交付其他草图及上轮评价。

## 当版决定

**采用总监 06 二创，等待用户看图。** 空间顾问先单看整图认出风车牧场和运草的角兽，补读长按跳实测后核对两口与草阶。总监先独立暂选，再结合两份评议和工程测量，撤回了错过驮兽必定下沟的假设，决定保留射击跳近路。上架的动机、卸草后的重逢和掉队的预告仍需验证。初读、动作事实、图文判断和实际试玩应分开使用。

接续从本批 group 的 selected / revision 开始。下个制作节点是动态灰盒，先看首访能否及时起跳避开梳齿，再看已拿过金晶的人双向经过时是否仍愿意借兽同行。若两向都只走沟、到起跳点才读到危险或掉队必挨打，返回总监重裁。当前 creative 为 pending，未启动整房灰盒或美术。

## 动作预验

工程角色用正式角色与一级脉冲枪，在独立的空旷直坎场景试了 3,815 组离散输入。重跑的 CSV 摘要一致。单跳峰值约 150，贴边起跳后第 22 个物理步向下开一枪约 304。距坎 0、24、64、96 起跳时，竖直向下或后偏 10、20、30 度，在第 18、20、22、24、26 步开枪的这些组合能翻上 275。原案两道约 200 的高坎无法单靠高度建立借兽的理由。未测手动瞄准、敌扰、限高及整房动态碰撞。

玩法顾问怀疑可以离开送草兽直接跳至左阶。另搭两个与图稿同尺寸同位置的落脚面，测试 168 组输入，复跑记录逐字节相同。角色中心在 x=1344、脚底 y=360 时向左长跳，第 22、30、40、50 步水平向右开一枪均落稳。红鸟附近 x=1071 的脚高随射击时机大幅变化。由此能确认空场射击跳可跨过间隔。能否避开红鸟、玩家是否愿意跟兽跑仍待整房验证。

## 复核

[本批归档](review.zip)包含重选记录、二创、顾问反馈、运动测量、裁决和手机页输入。新目录承接上批封存的图文、初读、独立判断和顾问记录。归档内 resume.py 仅记录当时从原退修点另建分支的方式。恢复已评审版本时使用以下命令，在当前提交且没有两批 build 的干净副本执行。手机页依赖 Python lxml。完整动作复跑还需要本项目的锁定 Godot、已导入的 production 和 Linux 共享内存。

```sh
test ! -e build/p11-panel && test ! -e build/p11-repick && test ! -e build/study-quill || exit 1
unzip -n docs/project/worklines/plains_panel/review.zip
unzip -n docs/project/worklines/plains_repick/review.zip
python3 tools/work_spatial.py build/p11-panel/group status
python3 tools/work_spatial.py build/p11-repick/group status
python3 tools/repick_reader/pack.py build/p11-repick/public build/p11-repick/mobile
python3 build/p11-repick/probe/check_step.py
# 可选，重新测量后核对
bash build/p11-repick/probe/run_landing.sh
bash build/p11-repick/probe/run_step.sh
python3 build/p11-repick/probe/check_step.py
```
