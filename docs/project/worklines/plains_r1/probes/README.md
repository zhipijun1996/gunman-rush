# R1a 反例输入

第一版主审独立编写。用同一套输入检验改版前后有没有改变玩家在下路需要作出的决定。它们是压力测试，玩法验收不考核指定节拍必须失败。仍需实测误入后能否读懂解法、换招和恢复。

先按[复测方法](../replay.md)装配。在项目根执行下面的片段。每次使用新的输出目录。若游戏房内仍有玩家，驱动会在循环结束后主动停，不代表到过出口。

```bash
set -eu
for probe in spam rhythm return2; do
  entry=d013
  if [ "$probe" = return2 ]; then entry=d012; fi
  out=$(mktemp -d "$PWD/build/m7-r1/$probe-XXXXXX")
  M7_ENTRY=$entry M7_OUT=$out M7_SIZE=960x540 \
    M7_DRIVER="$PWD/docs/project/worklines/plains_r1/probes/$probe.gd" \
    bash tools/m7r1/run.sh demo
  tail -1 "$out/trace.csv"
done
```

- spam 从右侧一直推左，每 71 步起跳，第 12 步朝下开枪。
- rhythm 同样推左，稍后起跳，改用 60 步周期。
- return2 从左向右，先按旧版时机尝试开箱，再以 60 步为周期跳射。

看 trace.csv 的房号、位置、过门、金币与生命。第 1 个物理步记作 dt=1。对照脚本自身的返回值没有过门断言。
