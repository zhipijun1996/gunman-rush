# M8.8 隔离宿主调用

把 `boot.gd`、`elements.gd`、`wire.gd` 放到已导入的 Godot 4.7.2 隔离项目 `res://lab/`。进入项目根目录，用绝对路径传入 JSON。回归脚本只依赖 Python 3 标准库与环境变量 `GODOT` 指向的可执行文件，默认命令为 `godot`。

```bash
godot --headless --fixed-fps 60 --script res://lab/boot.gd -- left "$PWD/input.json" "$PWD/trace.json" room="$PWD/room.json"
python3 /path/to/run_kit.py "$PWD" --out "$PWD/kit-results"
```

省略 `--out` 可用自动清理的临时目录。常驻模式把 `--` 后的参数换成 `server=/绝对路径/请求文件`，逐次原子写入与单次运行相同的参数数组，收到轨迹后再写下一次，最后写入 `["quit"]`。回放脚本示例为 `[[15,""],[24,"F",1,0],[74,"F",-1,0],[120,""]]`，每段按物理帧计时，LR 水平、J 按住跳跃，D 下穿、E 交互、F 松开射击在段首触发。

## 房间

```json
{
  "entrance":{"left":[400,470]},
  "solids":[], "ledges":[], "coins":[],
  "devices":[
    {"id":"platform.shot_rail","uid":"deck","x":400,"y":500,
     "params":{"platform_size":[320,24],"stations":[[0,0],[192,0]]}}
  ]
}
```

坐标单位为 px，向右、向下为正。入口按玩家中心，`entrance` 仅覆盖指定方向，旧默认 left、right、top 保留。bottom 默认中心 [278,1092]、静止，需自行提供脚下支撑。空币数组不触发拾取。启用 `shell:true` 时需另配 `lab/shell.gd`。含 `novel` 时默认载入 `res://lab/novel.gd`，如指定 `extra` 则只载入其指定的 `res://lab/extra_a.gd`、`res://lab/extra_b.gd` 或 `res://lab/extra_c.gd`，统一调用 `setup(lab,player,ctrl,policy,data.get("novel",{}))`。这些文件和截图脚本均非下列回归用例依赖。

`devices` 的 uid 默认为 device_加从零开始的下标。参数采用 `config/world_elements/definitions/<id>.json` 的 defaults，显式 params 覆盖 x、y。区域用 `bounds:[x,y,w,h]`。环境区仍默认风。装配使用 WorldElementCatalog 的定义、字段和跨实例连线校验，WorldRoomDocument 的类型转换与 WorldElementRuntime 的绑定和提案。OrdinaryRoomSession 子类只提供弹体作用域，不开档。回段执行 main 分区复位，新请求重建整个房间。

| 元素 | 放置与观测 |
|---|---|
| `platform.windchime_dandelion` | x、y 为中心。endpoint 或 route 每一项均为相对原点的偏移，route 不重复原点。逐帧看 devices[uid] 的 x、y、loaded、sink、clock。 |
| `platform.shot_rail` | x、y 为站系原点，stations 为局部偏移，含起站。受力片中心距台端 4 px、高出台面 13 px。看 station、destination、progress、settle、hits、flash 和 loaded。 |
| `surface.motion` | bounds 本身是实体，切掉重叠地面。surface_mode 取 sticky 或 ice。用玩家 vx、floor 和 jump 核对。脚跨相邻两面时，物理求解可短暂交替选中两侧。 |
| `switch.pressure`、`terrain.push_crate` | 中心放置。板的 accepted_load 设 player_and_marked_weight，箱的 pressure_weight 设 true 才可压板。板 links 示例为 `[{"target":"blades","output":"active","input":"set_active"}]`，接 uid 为 blades 且 mode 为 signal 的 hazard.retracting_spikes。 |
| `hazard.explosive_container`、`interaction.sound_lure`、`zone.projectile_drag` | 用中心放置容器和射击声源。雾带用 bounds。轨迹中 stage、investigating、rounds 分别记录容器阶段、调查者与本房实际弹体位置。详见配套 wire 测试。 |

伏壳甲虫写入 `enemies`，例如 `{"id":"shell_beetle","uid":"bug","x":400,"y":500,"escape_path":[[100,0],[150,100],[210,100],[270,200]]}`。x、y 是足底中心，四点相对足底，同向依次平跑、跃落、平跑、跃落，地形必须对应支撑。可用 settled 或 dead 布尔量构造已惊动或空壳重入，记忆限本请求。轨迹的 enemies 数组先列普通敌人，再列甲虫，后者带 uid、tuck、pinned、startled、dead。events 中的 bug:block、bug:tuck 等来自真实行为信号。

## 复核边界

`run_kit.py` 在固定 60 Hz 跑 19 组独立输入，验甲虫两次跃落、挡弹、缩壳、死亡与承重下穿，浮台载客、卸载、顶碰、回段复位，滑轨移动中与停稳时反向再射、端站、返程与碰墙，冰面制动、反向、黏地起跳，底口静止及旧续枪、风场。这里的基础枪每次有效命中甲虫只扣 1 点，第 9 次击杀。载客平台的物理位置可能落后逻辑进度一帧。此测试不覆盖正式存档、跨房事务或画面验收。
