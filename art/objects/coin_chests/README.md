# 公共金币宝箱美术

三档箱型共用同一只箱体从闭合到常驻打开的七帧表现。小箱是带铜铃的蓝木平盖箱，中箱是有三道铜箍的紫木拱盖箱，大箱采用带罗盘锁和四角金脚的宽壳。原生宽度分别为 50、59、68 世界单位。金额档位由金币宝箱机关持有。[实例与交互](../../../docs/data/mechanisms/interaction.coin_chest.md)

开箱成功后，从实际箱口散出由掉落服务持有的真币。短促金光使用项目现有的 chest-rays 像素特效。重进房间时，已开的箱子直接使用第七帧。[运行时精灵](../../../production/game/presentation/effects/art/coin_chest_sprite.gd)

## 晨潮正式图集

[原创矢量稿](dawn.svg)按上述三档尺寸重绘箱身、外盖、内衬和锁扣。正式工程的公共金币宝箱与预览直接预载同一张图集，无需环境变量。冻结工程与其他旧静态宝箱保持原样。

SVG 整页直出 [560×240 透明图集](../../../production/assets/objects/chests/coin_chest_dawn.png)。从上到下为小中大，帧号从左到右为 0–6，整格 80×80，无额外裁切，格内脚点 (40,76)。在仓库根目录用 Inkscape 1.4 重建后，可运行下列测试。最后一条需要图形显示，输出三行七列的实际精灵预览。

```sh
inkscape art/objects/coin_chests/dawn.svg --export-filename=production/assets/objects/chests/coin_chest_dawn.png
sha256sum art/objects/coin_chests/dawn.svg production/assets/objects/chests/coin_chest_dawn.png
bash tools/godot.sh --headless --editor --path production --import
bash tools/godot.sh --headless --path production --fixed-fps 60 --script res://tests/world_coin_chests.gd
bash tools/godot.sh --path production --rendering-method gl_compatibility --script "$PWD/art/objects/coin_chests/preview.gd" -- /tmp/chest-dawn.png
```

| 文件 | SHA-256 |
| --- | --- |
| dawn.svg | `378924315242a152dd211ee9cfb49c4f5e860b6f2db20abe95626bd924b0ff2b` |
| coin_chest_dawn.png | `6f6935ea8b6d495ce32e0cfe20b9a0d195c800323c0162c1e366dfdf685e6a16` |

## 旧版对照

旧稿来自三档宝箱六静态姿态。原始资产和生成记录保留在[来源清单](../../../assets/objects/chests/manifest.json)。脚本从原稿取出前盖和内衬，绕后侧铰轴逐段收短外盖投影、展开内盖，再做一次回弹。所有帧共享脚点，下半箱体及角脚固定；最终像素尺寸为 560×240。脚座配件取自该房间的区域机关材质。[烘焙程序](bake.py) · [三档七帧图集](../../../production/assets/objects/chests/coin_chest_motion.png)

[对照录制工具](../../../tools/m51/README.md)仅在 `chest-old` 中临时给三只陈列箱换上旧图。`chest-new` 和实际房间都使用正式图集。
