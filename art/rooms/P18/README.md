# P18 旧调律棚

从 P21 清场门进入的玩家先踏下院阶，在棚架内侧主动领取基础共鸣脉冲。右侧低院的铃靶处于独立射线上。回身可以借工台旁的四层检修木廊从屋顶进入 P09。玩家可随时离开练习，出口核验已有招式。

地形与横面用平原正式 TileSet 和木平台。室外景深沿用平原低地。房内主件的独立生成原画经去底、缩小、脚柱取样后与院内地面相接；原稿保留在本目录。运行 `python art/rooms/P18/bake.py` 重制正式组件。正式控制器专项为 `production/tests/plains_p18.gd`。

原画为本房委托 ImageGen 生成的正侧视调律棚，使用独立去底图，保留木构、暖灯工作台、钟和空练习廊，未改动地形图集。复核时运行 `bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p18.gd`。常驻测试从单独保存的 P21 胜利条件开始，随后两次过门、主动领取与射靶均走正式控制器。添加 `-- --clip` 时录棚内这一段。


## 领招、试射与屋顶提示

独立首玩从 d401 先爬钟楼再折返。领到共鸣脉冲后，需要回工作台再交互才见用法。另一位首玩能注意到圆盘，仍不明白它能领取。现行版本在工作台正面放置与演出相同的共鸣装置，玩家从西侧接近就能看到调律台用途。领取后装置和待领取提示消失，工作台仍可复读。领招画面提示瞄准右下练习铃，并显示当前键鼠、触控或手柄的技能操作。未领招上屋顶尝试 d011 时，门提示先到下方工作台，玩家落回可站稳的屋顶接收台。

用 P21 经 d401 写入的正式存档复现。 `full` 覆盖西门往返、掉头试射、同点打空重试、领招回执和屋顶双向过门。 `lock` 检查未领招时挡回原台及具体提示。 `skip` 验证领招后直接走屋顶。参数最后可传可写的绝对文件路径，`full` 会保存真实进入 P09 后的档。

```sh
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p18_delivery.gd -- /绝对路径/P18-d401.json full
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p18_delivery.gd -- /绝对路径/P18-d401.json lock
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p18_delivery.gd -- /绝对路径/P18-d401.json skip
```

[手机审核和实录](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p18/)

右下练习铃由浮铃芽的原位重凝规则负责。用同一实际 d401 存档传 `reform`，检查真实脉冲击倒、约 2 秒满血复活、再次命中及练习全程生命和金币相同。
