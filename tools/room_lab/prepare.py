"""Stage the current production runtime in a clean scratch directory for isolated room rehearsals."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys


HERE = Path(__file__).resolve().parent
SOURCE = HERE.parents[1] / 'production'


def prepare(root, verify):
    if root.is_relative_to(HERE.parents[1]):
        raise ValueError('请选择仓库以外的新临时目录')
    root.mkdir(parents=True, exist_ok=False)
    game = root / 'game'
    shutil.copytree(SOURCE, game, ignore=shutil.ignore_patterns('.godot', '.git', '__pycache__'))
    shutil.copytree(HERE / 'lab', game / 'lab')
    for name in ('kit', 'wire'):
        shutil.copytree(HERE / name, root / 'engine' / name,
                        ignore=shutil.ignore_patterns('results', 'fixtures', '__pycache__', 'home'))
    home = root / 'home'
    home.mkdir()
    env = dict(os.environ, HOME=str(home), GODOT_SILENCE_ROOT_WARNING='1')
    godot = env.get('GODOT', 'godot')
    subprocess.run([godot, '--headless', '--editor', '--path', str(game), '--import'],
                   check=True, env=env)
    if verify:
        if not __debug__ or env.get('PYTHONOPTIMIZE'):
            raise RuntimeError('回归需启用 Python 断言')
        env['M88_GAME'] = str(game)
        subprocess.run([sys.executable, str(root / 'engine/kit/run_kit.py'), str(game),
                        '--out', str(root / 'engine/kit/run')], env=env, check=True)
        subprocess.run([sys.executable, str(root / 'engine/wire/check.py')],
                       env=env, check=True, cwd=root / 'engine/wire')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--verify', action='store_true')
    args = parser.parse_args()
    prepare(args.directory.resolve(), args.verify)
