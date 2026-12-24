# P11 的 M7-R1 回执

使用 Python 3.11 及以上版本，在仓库根目录运行。请保留交接时的 Git 版本、回执 SHA-256 和原始媒体下载位置。媒体下载须保持原始字节，转码、网页截图和缩略图都无法复验。

## 封存

P11 完成 `next` 后，先核验原回执。若已收到用户决定，先按现有流程登记，再封存。

```sh
python3 tools/work_room_queue.py build/m7-r1/queue receipt P11 &&
python3 tools/m7r1/receipt.py seal
```

将 `build/m7-r1/receipt.zip` 和输出的 SHA-256 交给工程保管。凭据含匿名稿、私稿、SVG、选稿、区域组、评审、已登记的用户记录及封存的 `proof/source.zip`。保留源码包原字节，脚本不解开内层 ZIP。只保存有明确路径的交接材料，不收录像、全景或其他构建目录。凭据限 16 MiB。请勿公开私稿或将媒体提交到 Git。

## 在同版干净工作树复验

从可信交接记录取出 `receipt.zip` 放到 `build/m7-r1/`，将下载的 `run.mp4` 和 `P11.png` 放到该目录的 `proof/`。若历史版本有带数字后缀的媒体，按封存输出的清单一并放回原位。区域方向文件由同版仓库提供。不要提前解压。

用交接记录单独保存的 64 位 SHA-256 替换下方占位符。

```sh
python3 tools/m7r1/receipt.py restore '<SHA-256>' &&
python3 tools/work_room_queue.py build/m7-r1/queue receipt P11
```

脚本先检查凭据、原件哈希、路径和冲突，再向固定构建目录新建文件。已有队列、组、评审目录或同名文件时请换用干净工作树。若写入中断也请换干净工作树重试。以第二条命令输出的 `fingerprint`、`stage`、`user`、`art` 为准。恢复本身不改变用户决定或美术权限。

## R1 从新会话接续

把本目录的 receipt.zip 复制到干净工作树的 build/m7-r1/。用[送审页](scope.md)的原件，保留未转码字节。只需将下列四个文件保存到 build/m7-r1/proof/。返程视频另列于送审页，摘要与触控序列保留在 source 包内。

| 路径 | 原件 |
| --- | --- |
| run.mp4 | [首版正向](https://plains-fieldbook.zhipijun1996.chatgpt.site/r1-archive/P11-forward-27fa69ea0b55.mp4) |
| P11.png | [首版全景](https://plains-fieldbook.zhipijun1996.chatgpt.site/r1-archive/P11-map-7798b3ee90dd.png) |
| run2.mp4 | [修订版正向](https://plains-fieldbook.zhipijun1996.chatgpt.site/r1/P11-forward-63fefc65eeb4.mp4) |
| P112.png | [修订版全景](https://plains-fieldbook.zhipijun1996.chatgpt.site/r1/P11-map-4d1dca44e09b.png) |

另存的 runs.zip 仅用于核查指定探针的输入、轨迹和主审实走。位置与早期记录中的 build/m7-r1 相对，不要覆盖现存目录。回执恢复无需该包。归档材料只给复核和接续角色，不向新的创意作者转交历史稿或他评。

本版 receipt.zip 的 SHA-256 为 `01a4cbef79b9bf09d1243832dff75331295215195f703e12d62818898959938f`。在独立目录恢复后，原生回执与首次封存的输出逐字节一致。所需源码包含同版 production 中的世界房、配置和角色文件。先运行 restore 再读队列，提前运行队列 status 会创建空目录，恢复器会拒绝覆盖。
