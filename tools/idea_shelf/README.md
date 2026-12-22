# 玩法手记

只供创意封存后的交付员使用。每区每批使用唯一 edition，换案或换号需换批，避免误读旧选择。catalog.json 中 ideas 数组按两位编号递增，字段同区域征集，另加稳定 id 和短类别 tag。提供同号横图，使用可信静态 SVG，画布 800×420，内嵌资源，不含脚本与外链。下面命令还原本期页面。ART 为素材目录，OUT 为独立 HTML 文件名，保留项可省略。

```sh
python3 tools/idea_shelf/build.py docs/project/worklines/plains_m11/catalog.json "$ART" "$OUT" --region 风铃平原 --kept 铃禾、兜粉虫、蒲公英借伞 --count 三
```

在手机宽度逐号校对图文、展开、翻页、撤销、刷新、筛选、备注、复制与下载。存储与剪贴板不可用时确认可手动复制。核对导出与实际点选一致，测试数据不能入库。选择单首行是区域名、空格与批次，后续是编号、意向、标题。备注与整体意见以全角竖线分隔。风铃平原可用 work_market.py preview，其他区域须先配置对应的批次和知识记录。

## 同机位动作对照

区域机制用 --paired。按编号放 01a.svg、01b.svg，a 为动作前，b 为反应发生后。让独审先看窄屏同尺度、无文字的左右对照，再给规则和两种用法。tag 提示动作或条件，hook 只写反应，play 与 twist 分别讲不同用法。此模式不把内部画稿说明和风险发送到页面。两帧为概念图解，不能签实机。首批单图读者保留原版，改批次并独立存档。

```sh
python3 tools/idea_shelf/build.py docs/project/worklines/plains_m11/second/catalog.json "$ART" "$OUT" --region 风铃平原 --kept 铃禾、兜粉虫、蒲公英借伞 --count 三 --paired
```

本期 P-M11-3 复建命令如下，先核实用户的最新决定。两版的 05 编号只在各自批次内有效。

```sh
python3 tools/idea_shelf/build.py docs/project/worklines/plains_m11/third/catalog.json "$ART" "$OUT" --region 风铃平原 --kept 铃禾、兜粉虫、蒲公英借伞、气流与风源、惊跳蚱蜢 --count 五 --paired --rules docs/project/worklines/plains_m11/third/retained.json
```
