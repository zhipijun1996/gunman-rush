# P11 单房复测

从仓库根执行。沿用仓库锁定的 Godot、正式工程资源导入缓存与触控驱动。灰盒在 build 内独立装配。装配器从世界源投影固定的房间接口，清空实体、事件、场景和站点，单独调用新布局。P11.py、P11_scene.gd 和 P11.gd 分别保存布局、动态与两段手势。宿主共用 M7 的绘制和门接收逻辑，不调用 M7 的旧房间生成器。

## 正反实跑

```bash
set -eu
python3 tools/m7r1/assemble.py
for route in P11 P11_back miss; do
  M7_SIZE=960x540 bash tools/m7r1/run.sh "$route"
done
```

从 pr175 测试档副本定向入房。检查日志的 M7 PASS、目标房与门号，细查输出目录中的 trace.csv、tape.csv 和 finish.json。dt 按物理步计，frame 可能跨两个物理步。用同一版、同一方向和分辨率设置 M7_REPLAY 为原 tape.csv 绝对路径可复现输入。仅重放输入无法核定实际移动结果，仍要核对逐步位置、掉落与出口。M7_DRIVER 可另接独立操作，不接管角色位置、镜头和速度。

第三段 miss 是对照实验。它在和正向相同的地点起跳，但省去第 519 个物理步发射的一枪，预期结果为落入低处。它只测这段变化，成功不要求出门。另见[动作实测](feasibility.md)、[地形与补救](layout.md)与[一次反冲异常](inputtest.md)。

## 采集和复核

装好 Xvfb、FFmpeg 与 Pillow 后指定 XVFB 路径。每次用新的批次名。确保 /dev/shm 可用。全景和两段跟随录屏从同一版分别启动。全景暂停时隐藏 HUD，保留真实全房空间。录屏每秒 30 帧，物理每秒 60 步，无声。

```bash
batch=p11-$(date +%s)
export XVFB=/tmp/x46/usr/bin/Xvfb
for part in atlas P11 P11_back; do
  bash tools/m7r1/film/capture.sh "$batch" "$part"
  (cd "/dev/shm/r1film/$batch/$part" && sha256sum -c source.sha256 && sha256sum -c delivery.sha256)
done
```

新建送审证据可执行 `python3 tools/m7r1/evidence.py "/dev/shm/r1film/$batch"`。核对同一装配版本与手势源、逐步连续、双向出口、宝箱与拾取。改版用 `--revision 2` 等新编号保留旧件。复核已交版本优先使用[原件回执](restore.md)。重录会有不同的批次名与运行元数据，不可替代原件。

## 覆盖范围

不验证整区连续进度、邻房入场速度、真实手机触感或设备帧率。正式接入前还需用户裁定、系统整合独审、持久状态与邻房复测。当前实验不会替换正式工程或上一轮连线灰盒。
