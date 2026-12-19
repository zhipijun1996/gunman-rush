# M8.8 组件组合与复测

隔离宿主使用正式 `WorldElementCatalog` 装配。每项放入 `devices`，`uid` 在房内唯一，未填时为 `device_下标`。`x,y` 为对象中心，矩形 `params.bounds` 使用房内绝对坐标 `[左,上,宽,高]`。下列片段中地面顶面为 y=1043，压力板自带碰撞，左右实地为它留出 80 px。

```json
{
  "solids": [[0,1043,260,128],[340,1043,1580,128]],
  "devices": [
    {"id":"terrain.push_crate","uid":"box","x":160,"y":1011,"params":{"pressure_weight":true}},
    {"id":"switch.pressure","uid":"pad","x":300,"y":1049,"params":{
      "plate_size":[80,12],"accepted_load":"player_and_marked_weight","release_hold_s":0.6,
      "links":[{"target":"teeth","output":"active","input":"set_active"}]}},
    {"id":"hazard.retracting_spikes","uid":"teeth","params":{"mode":"signal","bounds":[670,1019,96,24]}}
  ]
}
```

- 左入口输入 `[[20,""],[78,"R"],[60,""]]`。默认货箱为 64×64，推速上限 100 px/s。未启用 `pressure_weight` 或未允许标记重物时，箱子不能压板。输出 `occupied` 立即跟随承重，`active` 延时释放，信号刺按收到的布尔量伸缩。容器和声源的输入是脉冲，不能直接连接踏板的布尔输出。
- `{"id":"hazard.explosive_container","x":302,"y":1019}` 默认引信 0.45 秒，爆炸半径 96 px。禁止被连锁引爆时在接收容器上设 `params.chain_enabled=false`。
- `{"id":"interaction.sound_lure","x":260,"y":986}` 可射响，搭配 `enemies` 中的 `{"id":"plains_patrol","x":405,"y":1025}`。默认听距 320，落脚搜索半径 96，冷却 2 秒，抵达后调查 3 秒。响叶地毯使用 `params.trigger_mode="ground_contact"` 以及 `params.bounds`，自带地面碰撞。
- `{"id":"zone.projectile_drag","params":{"bounds":[115,920,70,120],"speed_scale":0.5,"factions":["player"]}}` 仅减速玩家普通弹。可选阵营 `player`、`enemy`，默认两者。重叠取最低倍率。

## 回放与证据

```sh
# 在 prepare.py 创建的临时目录内运行
cd engine/wire
export HOME="$PWD/home"
python3 check.py
cat results/summary.json
```

脚本默认读取 ../../game，可用 `M88_GAME` 和 `GODOT` 指定隔离游戏根与引擎路径。Godot 4.7.2、固定 60 Hz、左入口、帧从 0 开始。运行会重建 21 对独立 `fixtures/*.room.json` 与 `*.input.json`，逐帧结果在 `results/*.trace.json`。单独运行 `python3 verify.py` 可复核现有轨迹。每帧 `devices[uid]` 记录箱体实际坐标、踏板本地与已提交信号、刺状态、容器阶段、声源命中次数与正在调查的敌人。雾的 `rounds` 为全房普通弹位置，包含区外与未匹配阵营，重叠雾的列表不要重复计数。

- `combined` 五项同场。帧 32 穿雾射响声源，85 爆炸使巡逻者生命 9→8，221 箱压板，251 刺完全伸出。爆炸扣血后仍继续调查。`investigate` 中直接射击在帧 81 打断调查，两次射铃命中仅响一次。`gap/quiet` 断路或听距不足均未改道。
- `push/unmarked` 同输入下只有标记箱触发踏板。`release` 帧 135 卸重，170 延时输出关闭。平齐接缝偶见 `occupied` 闪断一帧，`active` 保持稳定。`repress` 延时内落回板上不会关闭。`reset` 帧 92 触刺回段，箱、板和刺复位，持续按右时次帧箱额外移 1.67 px，`reset_neutral` 松手无偏移。
- `chain/isolated/shared` 检查连锁开关、引信和同帧伤害。双爆同帧，玩家生命 5→4，悬浮靶 9→7。`mist_*/sentry_*` 用弹体坐标差测得匹配玩家弹 20→10→5→10→20 px/帧、敌弹 4→2→4，未匹配阵营保持原速。

信号只走本次尝试的正式提案和接受流程，不写存档。以上为中性物理回放，未核验正式关卡、渲染或跨房保存。
