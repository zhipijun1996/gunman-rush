# P11 与角兽同行 · 单房正式美术

[手机审看](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-dawn/) · [整房](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-dawn/panorama.png) · [实际镜头](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-dawn/#frames) · [变身慢放入口](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-dawn/#transform) · [实机合片](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-dawn/film.mp4) · [g3 灰盒](https://plains-fieldbook.zhipijun1996.chatgpt.site/herd-g3/)

## 本房的画面与动作

区域总监用“风把一垄草抬过了沟”串起两岸。沿用 P06《晨潮》的草浪、青靛暗部、晨雾和斜光，远塔定位方向。风依次压过穗尖、旗与草束，收草人的动作把目光递向晾架。人物脚下、兽首前和金币飞行轨迹旁保留明暗差。

- 角兽伏地蓄势，击中躯体即可触发胸铃。收角、舒颈、肩背开翼、接人下沉与落岸回望保留同一张脸。开关反馈集中在响铃和背翼。
- 金色踏边跟随承托启停，收翼时仍可看见余羽。高处的梳齿、冲角与扑来的红鸟用带尖的朱红剪影标出危险。返程短板露出端面，悬架有可追溯的吊点。
- 系统独审在右口下射时复现触顶，返程同样能触及顶界。保留天空，仅在贴近时沿实际边界起风纹。浅色风车前的短线较淡，低帧率下能否稳定看清仍待设备验证。
- 单房重放保留正式角色与动作、原来向、镜头、伤害和领取规则。玩家在中段实际被驮行后才会送出一枚面值 5 的金币，到手才记账。留在兽背可能连续撞刺。落入草洼后仍有路能回上层。

## 审看与复跑

本版 dawn12 通过整程质量主审和区域总监复核，待用户审看。角兽刨地预警相对轻，听到铃响还要看是否收角展背。整房 3400 × 1175，镜头按 800 × 450 原帧导出。43.17 秒合片按 0、14.87、28.85 秒切到同行、草洼、已领取返程。三段均为按输入重放的独立 Godot 实录。60 帧是编码帧率。手机页做过 Chromium 移动模拟，实体机性能、Safari 与触控游玩尚未验收。

检查五种路线、四种绕取、29 与 30 步承托、间歇重登和死亡重进。末次仅修正触顶反馈和翼缘变色，重新录制三路并逐字节核对 g3 输入及 2,566 步物理日志。手机站源版本 `79a9bde32985d695fea685329deb3d757dd7fcd9`。审看图、录像、录制所用的工作树均以摘要为准，录制时的 HEAD 指向灰盒基线。详见[独审与批次记录](art-review.zip)。

使用锁定工具链和已导入的 production 资源。按[手机页工具说明](../../../../tools/p11_album/README.md)安装录制与验证依赖。批次和输出目录须未使用过。

```bash
bash tools/p11_herd/run.sh
python3 tools/p11_herd/check_routes.py
python3 tools/p11_herd/check_reach.py
python3 tools/p11_herd/check_cargo.py
bash tools/p11_herd/test_controls.sh
bash tools/p11_herd/record.sh verify_art
batch=/dev/shm/herd/film/verify_art
work=/dev/shm/herd/review_art
mkdir -p "$work"
python3 -B tools/p11_album/pack.py "$batch" "$work/final" --stage art > "$work/final.json"
TMPDIR="$work" node tools/p11_album/verify.cjs "$work/final" "$work/final.json" "$work"
```

## 制作范围

P11 以《晨潮》风铃平原为基准，使用审核通过的 5 值金币版灰盒。用户授权单房美术。正式世界接缝、正式物种入库、旧档迁移与跨房经济另行验收。正式世界已有 `scatter22_P11`，接入时要核对 `lee_coins` 的一次性绑定，避免把隔离试作的 `p11:herd` 重复计入。

## 美术授权与复核依据

灰盒基线 `6040de93c463dbbbed0d09b8846be20c735a50e5`。已对照手机站点的 g1、g3 原图与主片，源文件、实录和动作输入归档，保留两版独立记录。原总监会话不可用，本次由接任的区域总监复核连续体验后裁决。[g3 凭据](g3.zip) 中 `group3/` 为当前灰盒门槛，`g3/` 为报告、许可及原版源码快照，`g3-review/` 含自排输入、实走日志与首遇原始记录。灰盒指纹为 `028e196851dc0c522b8bd00e2fa49754f020f8829ed23a8de1cad4f4818c4533`。

在无既有批次的干净副本，从[灰盒交接](scope.md#g1-交接与恢复)按步骤恢复 g1。SITE 使用审看站提交 `72c0d6829c569759dce5d5055a174d48cafec3af` 或保留这两版的后续副本。在仓库根目录补入 g3 原件，工具会拒绝摘要变化。

```bash
unzip -n docs/project/worklines/plains_herd/g3.zip
cp "$SITE/dist/herd-g3/together.mp4" "$SITE/dist/herd-g3/panorama.png" build/p11-herd/g3/
python3 tools/work_grey_gate.py build/p11-herd/group3 art
```
