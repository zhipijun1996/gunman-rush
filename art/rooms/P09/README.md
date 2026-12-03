# P09 果篱前庭引道

v45 实机基线从调律棚的顶门接住玩家，三段石阶上到岔台。西侧回镇闩从 P09 一侧首次开启。新一轮把东侧引道和 G01 接收段改作封闭厂房入口，见[工厂收料厅草图](redesign.md)。

在仓库根目录运行触控路线实测。

```sh
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/plains_p09.gd
```

传入 `-- --checkpoint "$PWD/build/plains-v45/P09-d011.json"` 可复走实际从 P18 过门生成的存档。[手机审核](https://gunman-room-review.zhipijun1996.chatgpt.site/plains/p09/)
