"""Run after regress_g.sh. Also covers reversing during the curtain and letting go."""
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from compare import OUT, digest, encode, parity, require


def replay(item):
    name, actions = item
    path = OUT / ('turn_' + name + '.json')
    path.write_text(json.dumps(actions))
    subprocess.run(['env', 'A07_INPUT=' + str(path), 'bash', 'experiments/a07/run.sh',
                    'G', 'sim', 'turn_' + name], check=True)
    return OUT / ('G-turn_' + name + '-sim')


def main():
    base = Path(__file__).parent
    cases = {key: json.loads((base / (key + '.json')).read_text())
             for key in ['recover', 'twice', 'early']}
    cases['release'] = cases['early'][:-3] + [{'n': 2, 'x': -1}, {'n': 40}]
    with ThreadPoolExecutor(max_workers=2) as pool:
        paths = dict(zip(cases, pool.map(replay, cases.items())))
    require(len({digest(path/'source.sha') for path in paths.values()}) == 1, 'mixed versions')
    for name, ref in [('recover', 'G-recover-film'), ('twice', 'G-twice-keys')]:
        parity(encode.checked(paths[name]), encode.checked(OUT / ref))
    held = encode.checked(paths['early'])
    lifted = encode.checked(paths['release'])
    require(held[1145]['crossing'] and held[1145]['input']['x'] == -1, 'turn not under curtain')
    require(held[1150]['axis'] < 0 and held[1150]['x'] < 2218, 'lost early turn')
    require(all(r['axis'] == 0 and r['x'] == 2218 for r in lifted[1150:]), 'ghost input')
    print('Held turn, release and both recorded paths verified')


if __name__ == '__main__':
    main()
