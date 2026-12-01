# 公共金币宝箱美术

三档箱型共用同一只箱体从闭合到常驻打开的七帧表现。小箱是带铜铃的蓝木平盖箱，中箱是有三道铜箍的紫木拱盖箱，大箱采用带罗盘锁和四角金脚的宽壳。原生宽度分别为 50、59、68 世界单位。金额档位由金币宝箱机关持有。[实例与交互](../../../docs/data/mechanisms/interaction.coin_chest.md)

原稿是项目已采用的三档宝箱六静态姿态。原始资产和生成记录保留在[来源清单](../../../assets/objects/chests/manifest.json)。脚本从原稿取出前盖和内衬，绕后侧铰轴逐段收短外盖投影、展开内盖，再做一次回弹。所有帧共享脚点，下半箱体及角脚固定；最终像素尺寸为 560×240。脚座配件取自该房间的区域机关材质。[烘焙程序](bake.py) · [三档七帧图集](../../../production/assets/objects/chests/coin_chest_motion.png)

开箱成功后，从实际箱口散出由掉落服务持有的真币。短促金光使用项目现有的 chest-rays 像素特效。重进房间时，已开的箱子直接使用第七帧。[运行时精灵](../../../production/game/presentation/effects/art/coin_chest_sprite.gd)

在仓库根目录执行下列命令，可重建图集并用 Godot 的真实精灵生成三行七列的原生透明预览。最后一条需要图形显示；每格分别核对帧号和地面锚点。

```sh
python3 art/objects/coin_chests/bake.py
bash tools/godot.sh --headless --editor --path production --import
bash tools/godot.sh --path production --rendering-method gl_compatibility --script "$PWD/art/objects/coin_chests/preview.gd" -- /tmp/chest-poses.png
```
