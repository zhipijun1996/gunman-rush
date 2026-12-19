#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
a=experiments/a07
A07_INPUT="$a/recover.json" bash "$a/run.sh" G sim recover
A07_INPUT="$a/recover.json" bash "$a/run.sh" G film recover
A07_INPUT="$a/twice.json" A7_KEYS=1140,1166,1197,1210,1248,1266,1280,1298,1318,1350,1410 bash "$a/run.sh" G keys twice
python3 -B - <<'PY'
import sys
sys.path.insert(0, 'experiments/a07')
from compare import OUT, encode
encode.BASE = OUT
encode.export('G-recover', compare=True)
PY
python3 -B "$a/verify_g.py"
