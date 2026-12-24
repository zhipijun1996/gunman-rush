#!/usr/bin/env bash
# Replay the same combat and the previous player's failed exit, followed by a return.
set -euo pipefail
cd "$(dirname "$0")/../.."
a=experiments/a07
out=build/a07
mkdir -p "$out"
python3 - "$a" "$out" <<'PY'
import json, sys
from pathlib import Path
src, out = map(Path, sys.argv[1:])
parts = [json.loads((src / name).read_text()) for name in ('pilot.json', 'return.json')]
(out / 'detour.json').write_text(json.dumps(parts[0] + parts[1]) + '\n')
PY
for route in show detour; do
    if [[ $route == detour ]]; then export A07_INPUT="$out/detour.json"; else unset A07_INPUT; fi
    bash "$a/run.sh" F sim "$route"
    bash "$a/run.sh" F film "$route"
    python3 -B - "$route" <<'PY'
import sys
sys.path.insert(0, 'experiments/a07')
from compare import OUT, encode
encode.BASE = OUT
encode.export('F-' + sys.argv[1], compare=True)
PY
done
python3 -B "$a/verify_f.py"
