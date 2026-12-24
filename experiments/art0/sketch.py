"""Print a text-free overview of the ART.0 room, in world coordinates."""
import json
from pathlib import Path

plan = json.loads(Path(__file__).with_name("layout.json").read_text())
rocks = [(x, y, x + w, y + h) for x, y, w, h in plan["ground"]]
width = max(r for _, _, r, _ in rocks)
height = max(b for _, _, _, b in rocks)


def gaps(start, end, spans):
    """Yield the uncovered parts of an interval."""
    for left, right in sorted(spans):
        if left >= end:
            break
        if left > start:
            yield start, left
        start = max(start, right)
    if start < end:
        yield start, end


def exit_mark(x, y, angle, span):
    # Local positive Y points into the room.
    print(f'<g transform="translate({x} {y}) rotate({angle})">'
          f'<rect x="{-span/2}" width="{span}" height="108" fill="url(#light)"/>'
          '<path d="M-26 37L0 14L26 37" stroke="#f1f6fa" stroke-width="9" '
          'fill="none" stroke-linejoin="round"/></g>')


print(f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
      f'viewBox="0 0 {width} {height}">')
print('''<defs>
<linearGradient id="stone" x2="0" y2="1">
  <stop stop-color="#444d57"/><stop offset="1" stop-color="#343d48"/>
</linearGradient>
<linearGradient id="light" x2="0" y2="1">
  <stop stop-color="#dae9f7" stop-opacity=".28"/>
  <stop offset="1" stop-color="#dae9f7" stop-opacity="0"/>
</linearGradient>
</defs>
<rect width="100%" height="100%" fill="#191e25"/>''')

# One compound fill avoids hairline cracks where collision boxes touch.
stone = ''.join(f'M{l} {t}H{r}V{b}H{l}Z' for l, t, r, b in rocks)
print(f'<path fill="url(#stone)" d="{stone}"/>')
walls, floors = [], []
for l, t, r, b in rocks:
    if t:
        for a, z in gaps(l, r, ((x, u) for x, y, u, v in rocks if y < t <= v)):
            floors.append(f'M{a} {t}v6H{z}v-6Z')
    if b < height:
        for a, z in gaps(l, r, ((x, u) for x, y, u, v in rocks if y <= b < v)):
            walls.append(f'M{a} {b}H{z}')
    for edge, delta in ((l, -0.5), (r, 0.5)):
        if edge in (0, width):
            continue
        blockers = ((y, v) for x, y, u, v in rocks if x < edge + delta < u)
        for a, z in gaps(t, b, blockers):
            walls.append(f'M{edge} {a}V{z}')
print(f'<path stroke="#7d8b98" stroke-width="4" d="{"".join(walls)}"/>')
print(f'<path fill="#c1cdd5" d="{"".join(floors)}"/>')

# Find the open seam on each side. Indicate the clear drop beside the bottom ledge.
for y, angle in ((0, 0), (height, 180)):
    spans = [(l, r) for l, t, r, b in rocks if t <= y <= b]
    if y == height:
        spans.extend((x, x + w) for x, h, w in plan["ledges"] if height - h < 108)
    (a, z), = gaps(0, width, spans)
    exit_mark((a + z) / 2, y, angle, z - a)
for x, angle in ((0, -90), (width, 90)):
    (a, z), = gaps(0, height, ((t, b) for l, t, r, b in rocks if l <= x <= r))
    exit_mark(x, (a + z) / 2, angle, z - a)

points = ' '.join(f'{x},{y}' for x, y in plan['track'])
print(f'<polyline points="{points}" fill="none" stroke="#98a6b3" '
      'stroke-dasharray="16 11" stroke-width="6"/>')
for x, y in plan["track"]:
    print(f'<circle cx="{x}" cy="{y}" r="5" fill="#1a1f26" stroke="#bac7d1" stroke-width="3"/>')
for x, y, w in plan["ledges"]:
    print(f'<g transform="translate({x} {y})" fill="#80dcff">'
          f'<rect width="{w}" height="10" opacity=".24"/>'
          f'<path d="M0 0h{w}v10h-6v-2H6v2H0Z"/></g>')
for x, y in plan["hooks"]:
    print(f'<g transform="translate({x} {y})" fill="#a5dcf3">'
          '<circle r="27" opacity=".10"/><circle r="4"/>'
          '<path d="M0 -23V-14M-10 10A14 14 0 1 1 10 10" fill="none" '
          'stroke="#a5dcf3" stroke-width="5"/></g>')

x, y = plan["prize"]
print(f'<g transform="translate({x} {y})" fill="#70e5cb">'
      '<circle r="26" opacity=".12"/><path d="M0 -14L12 0L0 14L-12 0Z"/></g>')
x, y = plan["spawns"][0]
print(f'<g transform="translate({x} {y})" fill="#ffd16c">'
      '<circle r="28" opacity=".12"/>'
      '<rect x="-12" y="-18" width="23" height="15" rx="5"/>'
      '<path d="M-9 -2H9L12 9H9V18H2V10H-3V18H-10Z"/>'
      '<rect x="-12" y="-13" width="14" height="5" rx="2" fill="#191e25"/></g></svg>')
