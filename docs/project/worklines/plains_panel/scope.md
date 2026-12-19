# P11 两轮六案 · 创意总监测试

[手机评议](https://plains-fieldbook.zhipijun1996.chatgpt.site/panel/) · [原版和二创](https://plains-fieldbook.zhipijun1996.chatgpt.site/panel/#compare) · [逐案判断](https://plains-fieldbook.zhipijun1996.chatgpt.site/panel/#cases) · [复评流程](../../panel.md)

用户在[第三轮](../plains_r3/scope.md)和[第四轮](../plains_r4/scope.md)亲审后授权总监测试。两轮各四份，两份图文完全相同，只计一次。核对原批次图文后另起复评，原队列和手机页保持原样。读图时不给轮次、作者、用户偏好和提问来源。下表仅供结案后核对，严禁投给作者或审稿人。

| 总监匿名号 | 第三轮手机编号 | 第四轮手机编号 |
| --- | --- | --- |
| 01 | 01 | — |
| 02 | — | 04 |
| 03 | 03 | 03 |
| 04 | — | 01 |
| 05 | 04 | — |
| 06 | 02 | 02 |

## 评议经过

总监独立读图，记录第一眼误读和去向。揭示玩法后，独立暂选 04，最强替代是 02。空间顾问与玩法顾问分别审阅六份。总监随后读两份意见和当地自然环境，维持暂选，撤回了玩家多等一下就能发现分路的假设。到岔路时的可见范围，以及晚走是否能同时获得安全与奖励，成为改稿的关键问题。原作者仅收到自己的图文、脱敏问题和草原摘要，另交一版。同一位总监比较两版。

## 终审与独立复尺

**退修二创，未选定任何版本。** 总监希望保留草捆演示金虫接应的时机和回程选择，指出桥下快路可能失效。空间顾问随后单独量图，未获知总监数值。按二创 SVG 主体轮廓，桥底和土阶在 x=1149–1172 重叠 23，净高 674−641=33。角色高 36。上一级与桥角之间仅 1110−1085=25，角色宽 24。即便草帘只作装饰，贴轮廓实心碰撞仍有风险。碰撞类型和运动轨迹有待实测。

**下次交接** 保留本轮封存，先让原作者处理快路进出和转角空间，重新核对首阵风提前穿桥和等高路各能争取什么。重新裁决后才考虑动态灰盒。当前状态为 revise，creative 为 pending。不得将暂选编号视作获批的制作版本。

## 证据边界

六份旧稿均保留原貌。新机制中的区域摘要不会追溯影响旧稿。P05、P13、P15、P11 各四包只做输入核验，不能用来论证跨房创意稳定性。每房核对四包共同事实、匿名字段、提问差异与派发文件。摘要只说明交付材料，无法追踪共享工作区的实际读取。此轮仅评图文，无动态灰盒、实机结论或正式制作批准。

## 恢复

[调度归档](review.zip)保存本批、初读、独立判断、顾问反例、二创、裁决、投递文件摘要、分包试验与手机展示材料。初读见 first.json，独立判断见 independent.json，顾问原文在 space.json 与 play.json，决策变化见 rationale.txt，脱敏提问和六案取舍见 plan.json，终审见 verdict.json。只交 public 给送审人员。下列命令在同提交的干净副本执行，手机页生成需要 Python lxml。

```sh
test ! -e build/p11-panel || exit 1
unzip -n docs/project/worklines/plains_panel/review.zip
python3 tools/work_spatial.py build/p11-panel/group status
python3 tools/panel_reader/pack.py build/p11-panel/public build/p11-panel/mobile
L=build/p11-panel PYTHONPATH=tools python3 build/p11-panel/check_cross.py
```
