#!/bin/bash
set -eu
cd "$(dirname "$0")"
cat bell/*.gd > "$1/words"
pyftsubset /usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc --font-number=2 --text-file="$1/words" --unicodes=U+0020-007E --output-file=bell/story.otf
