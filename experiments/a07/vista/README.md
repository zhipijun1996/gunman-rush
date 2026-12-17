# 风穿过驿闸 · 远坡

[远景脚本](../vista.gd)以战斗中心 (1150,515) 为视差原点。日心 (1034,346)，左上晨光越过坡肩。三层草坡从远到近锚在 (−50,327)、(−50,324)、(−50,300)。穗尖的风从西往东走，每 5.5 秒一阵。沿坡每隔 24 单位取样，受风处偏转、压低、露出亮面，根部保持固定。右侧高坡进入中板后方时逐渐失去暖色，留下能衬出脚和浅槽的雾谷。

## 来源与重绘

- 草坡原稿 [paint.cpp](paint.cpp) 沿用 [P06 草浪的笔刷](../../art2/vista/paint.cpp)，重新定义了三条山脊、光色、雾和顺风笔势。没有外部素材。种子 1598。在本目录执行 `g++ -O2 paint.cpp -l:libcairo.so.2 -o /tmp/plains07 && /tmp/plains07` 重绘三张图。程序还会输出若干 x 的草线 y，装配远坡时另加各层锚点 y 与 300 的差值。游戏只读 PNG。
- 共用 [V4 晨空](../../art15/v4/meadows.png) 顶部 1672 × 416 和 [风车图集](../../art15/v4/props/mill.png)。图集按 [P06 取样范围](../../art2/vista/README.md) 读取，塔身与转帆同步水平翻转，让旧旗顺风。来源与使用条件见 [V4 素材说明](../../art15/v4/props/README.md) 与 [方向说明](../../art15/v4/direction.md)。

```
e312039f392e3e983e2b579644ff3a9183337b3d3c5ff637ec40cdb006d735a3  east0.png
fe5fd38305abfca94c3e1d60b217878b0c5ad23e75a9c50c3f84a2ebe3f49909  east1.png
4be69acb0ca18cf7f2c2f2b95b64c6a9dba2f4eb215c16f649358f516945ccbf  east2.png
6afaa68591de8bc8b930724c57eb599800ca67431921e37adfc02a765503f69e  meadows.png
985a2c9ccd9367ab3752b33d4a9fd7080f8437dcbe9dddeaaf3bee8047fd074d  mill.png
```
