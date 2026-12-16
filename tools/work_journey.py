"""给连续实走录像找回看时段。示例

python3 tools/work_journey.py build/space1/v3/reverse.csv --source script

每个物理 tick 一行，必填 tick,x,y,cx,cy（角色中心与镜头中心，世界单位）。
按首样本归零，区间秒数为两端样本时间差。录制时长另含最后一帧。
默认尺度取自 space1/main.gd 的 VIEW 和拾取检查矩形，按实际录制调整。
屏幕坐标以左上为 (0,0)，右下为 (1,1)，不裁切越界值。只给回看线索。
"""
import argparse
import csv
from itertools import groupby, pairwise
import json
import math
from pathlib import Path


REQUIRED = {'tick', 'x', 'y', 'cx', 'cy'}
FLAGS = {'grounded', 'jump', 'held', 'drop', 'collected'}
INPUTS = {'axis', 'jump', 'held', 'drop', 'aim_x', 'aim_y', 'hook_x', 'hook_y'}


def read_trace(file):
    reader = csv.DictReader(file, strict=True)
    names = reader.fieldnames or []
    if not REQUIRED.issubset(names) or len(names) != len(set(names)) or '' in names:
        raise ValueError('需要 tick,x,y,cx,cy 和唯一非空的列名')
    fields = set(names) & (REQUIRED | FLAGS | INPUTS | {'step', 'exit'})
    rows = []
    for raw in reader:
        try:
            if None in raw or None in raw.values():
                raise ValueError('列数不符')
            row = {}
            for key in fields:
                if key in ('tick', 'step', 'exit'):
                    value = int(raw[key])
                    if value < 0:
                        raise ValueError(f'{key} 需要非负整数')
                else:
                    value = float(raw[key])
                    if not math.isfinite(value) or (key in FLAGS and value not in (0, 1)):
                        raise ValueError(f'{key} 值无效')
                row[key] = value
            if rows and row['tick'] != rows[-1]['tick'] + 1:
                raise ValueError('每个 tick 需要连续且仅记录一次')
            if rows and rows[-1].get('exit') and row['exit'] != rows[-1]['exit']:
                raise ValueError('exit 后状态改变，请拆分实录')
        except ValueError as exc:
            raise ValueError(f'第 {reader.line_num} 行 {exc}') from exc
        rows.append(row)
    if len(rows) < 2:
        raise ValueError('至少需要两个样本')
    return rows


def motion(pair):
    a, b = pair
    dx, dy = b['x'] - a['x'], b['y'] - a['y']
    if not dx and not dy:
        return 'still'
    if abs(dx) >= abs(dy) and a.get('grounded', 1) and b.get('grounded', 1):
        return 'right' if dx > 0 else 'left'
    return 'other'


def segments(rows):
    start = 0
    for kind, group in groupby(pairwise(rows), motion):
        end = start + sum(1 for _ in group)
        yield kind, start, end
        start = end


def reversals(rows):
    """Join equal-x pauses. Retain only the shared x extent of consecutive legs."""
    moving = [(i, b['x'] > a['x']) for i, (a, b) in enumerate(pairwise(rows))
              if a['x'] != b['x']]
    legs = []
    for _, group in groupby(moving, key=lambda item: item[1]):
        steps = list(group)
        legs.append((steps[0][0], steps[-1][0] + 1))
    for (start, turn), (leave, end) in pairwise(legs):
        x = rows[turn]['x']
        overlap = min(abs(x - rows[i]['x']) for i in (start, end))
        # Include the sample crossing the overlap boundary on each side.
        while abs(x - rows[start + 1]['x']) >= overlap:
            start += 1
        while abs(x - rows[end - 1]['x']) >= overlap:
            end -= 1
        yield overlap, start, turn, leave, end


def report(rows, args):
    w, h = args.view
    bw, bh = args.body
    count = len(rows)
    stop = next((i for i, row in enumerate(rows) if row.get('exit')), count - 1)
    rows = rows[:stop + 1]
    inputs = sorted(INPUTS.intersection(rows[0]))

    def stamp(i):
        return {'tick': rows[i]['tick'], 's': round(i / args.hz, 6)}

    def screen(i):
        row = rows[i]
        return (0.5 + (row['x'] - row['cx']) / w, 0.5 + (row['y'] - row['cy']) / h)

    def clip(start, end):
        a, b = rows[start], rows[end]
        dx = b['x'] - a['x']
        ys = [row['y'] for row in rows[start:end + 1]]
        result = {
            'start': stamp(start), 'end': stamp(end), 'seconds': round((end - start) / args.hz, 6),
            'from_xy': [a['x'], a['y']], 'to_xy': [b['x'], b['y']],
            'dx_views': round(dx / w, 4), 'dx_bodies': round(dx / bw, 3),
            'y_span_bodies': round((max(ys) - min(ys)) / bh, 3),
            'camera_delta': [round(b[k] - a[k], 3) for k in ('cx', 'cy')],
            'screen_range': [[round(min(axis), 5), round(max(axis), 5)]
                             for axis in zip(*(screen(i) for i in range(start, end + 1)))],
        }
        # Inputs on row i produced the transition from i-1 to i.
        motion_rows = rows[start + 1:end + 1]
        if inputs:
            result['nonzero_input_ticks'] = {k: sum(bool(r[k]) for r in motion_rows)
                                             for k in inputs if any(r[k] for r in motion_rows)}
        if 'step' in a and motion_rows:
            result['steps'] = [motion_rows[0]['step'], b['step']]
        return result

    def extrema(axis):
        def point(op):
            i = op(range(len(rows)), key=lambda j: screen(j)[axis])
            return dict(stamp(i), screen_xy=[round(v, 5) for v in screen(i)])
        return [point(min), point(max)]

    spans = sorted(segments(rows), key=lambda s: s[2] - s[1], reverse=True)
    runs = [(i, j) for kind, i, j in spans if kind in ('left', 'right')]
    still = [(i, j) for kind, i, j in spans if kind == 'still']
    turns = sorted(reversals(rows), key=lambda t: t[0], reverse=True)
    return {
        'file': str(args.csv), 'source': args.source, 'hz': args.hz,
        'view': args.view, 'body': args.body, 'body_in_view': [bw / w, bh / h],
        'recorded_seconds': round(count / args.hz, 6), 'post_exit_ticks': count - len(rows),
        'exit': rows[-1].get('exit'), 'journey': clip(0, stop),
        'screen_x_extrema': extrema(0), 'screen_y_extrema': extrema(1),
        'inputs_recorded': inputs, 'grounded_recorded': 'grounded' in rows[0],
        'horizontal': [clip(i, j) for i, j in runs[:args.top]],
        'stationary': [clip(i, j) for i, j in still[:args.top]],
        'x_reversals': [dict(clip(i, j), overlap_views=round(overlap / w, 4),
                             turn=stamp(turn), leave=stamp(leave))
                        for overlap, i, turn, leave, j in turns[:args.top]],
        'notes': [
            '秒数从首样本算起，journey 截至首次 exit 或末样本。screen_range 为横纵两轴的最小与最大值，左上为零，右下为一。',
            '水平段按时长列出，逐帧横向位移主导且同向，有 grounded 时限于接地。静止段按位置不变的时长列出。',
            '折返按去回两段的水平投影重叠排序，可能处于不同高度，需对照实走。',
            '脚本停顿请核对步骤和输入，不能解释为玩家犹豫。' if args.source == 'script'
            else '静止只表示位置不变，不能推断操作意图。',
        ],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('csv', type=Path)
    parser.add_argument('--source', choices=('script', 'manual', 'unknown'), default='unknown')
    parser.add_argument('--hz', type=float, default=60, help='物理 tick 频率，默认 60')
    parser.add_argument('--view', nargs=2, type=float, default=[800, 450], metavar=('W', 'H'))
    parser.add_argument('--body', nargs=2, type=float, default=[24, 36], metavar=('W', 'H'))
    parser.add_argument('--top', type=int, default=3, help='每类最多显示的片段数，默认 3')
    args = parser.parse_args()
    if not all(math.isfinite(n) and n > 0 for n in [args.hz, *args.view, *args.body]) or args.top < 1:
        parser.error('频率、尺寸与片段数必须为有限正数')
    try:
        with args.csv.open(encoding='utf-8-sig', newline='') as file:
            result = report(read_trace(file), args)
        print(json.dumps(result, ensure_ascii=False, indent=2, allow_nan=False))
    except (OSError, ValueError, csv.Error, OverflowError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()
