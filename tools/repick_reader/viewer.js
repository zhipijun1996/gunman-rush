'use strict';

const get = id => document.getElementById(id);
const dialog = document.querySelector('dialog');
const stage = get('stage'), view = get('view'), sheet = get('sheet');
const width = 3400, height = 1175;
const clamp = (n, lo, hi) => Math.min(hi, Math.max(lo, n));
const pointers = new Map();
// Store the centre in drawing units. Both SVGs have identical bounds.
let x, y, crop, scale, factor;

function fitScale() {
  return Math.min(stage.clientWidth / width, stage.clientHeight / height);
}

function render() {
  if (!dialog.open || !fitScale()) return;
  scale = crop ? Math.min(stage.clientWidth / 800, stage.clientHeight / 450) : fitScale() * factor;
  const w = crop ? 800 * scale : stage.clientWidth;
  const h = crop ? 450 * scale : stage.clientHeight;
  const dx = Math.min(width / 2, w / (2 * scale));
  const dy = Math.min(height / 2, h / (2 * scale));
  x = clamp(x, dx, width - dx);
  y = clamp(y, dy, height - dy);
  Object.assign(view.style, {width: w + 'px', height: h + 'px'});
  Object.assign(sheet.style, {
    width: width * scale + 'px', height: height * scale + 'px',
    left: w / 2 - x * scale + 'px', top: h / 2 - y * scale + 'px'
  });
  get('less').disabled = !crop && factor <= 1;
  get('more').disabled = !crop && factor >= 12;
  get('crop').setAttribute('aria-pressed', String(crop));
  get('hint').textContent = crop ? '800 × 450 静态裁切 · 拖动查看 · 点右口复位' :
    '草图 ' + Math.round(factor * 100) + '% · 双指缩放 · 同位置切换';
}

function reset(local) {
  crop = local;
  x = crop ? 3352 : width / 2;
  y = crop ? 750 : height / 2;
  factor = 1;
  render();
}

function zoom(ratio, point) {
  const next = clamp(scale * ratio / fitScale(), 1, 12);
  if (point) {
    const box = stage.getBoundingClientRect();
    const delta = 1 / scale - 1 / (fitScale() * next);
    x += (point.x - box.left - stage.clientWidth / 2) * delta;
    y += (point.y - box.top - stage.clientHeight / 2) * delta;
  }
  factor = next;
  crop = false;
  render();
}

function select(id) {
  const link = document.querySelector('[data-id="' + id + '"]');
  sheet.src = get('raw').href = link.href;
  sheet.alt = link.querySelector('img').alt;
  for (const key of ['original', 'revision'])
    get(key).setAttribute('aria-pressed', String(id === key));
}

function openReader(id, local) {
  select(id);
  dialog.showModal();
  reset(local);
}

if (dialog.showModal) {
  get('preview').hidden = false;
  get('start').onclick = () => openReader('original', true);
  for (const link of document.querySelectorAll('[data-id]')) link.onclick = event => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    openReader(link.dataset.id, false);
  };
}
get('close').onclick = () => dialog.close();
dialog.onclose = () => pointers.clear();
get('original').onclick = () => select('original');
get('revision').onclick = () => select('revision');
get('fit').onclick = () => reset(false);
get('crop').onclick = () => reset(true);
get('less').onclick = () => zoom(1 / 1.6);
get('more').onclick = () => zoom(1.6);
if (window.ResizeObserver) new ResizeObserver(render).observe(stage);
else window.addEventListener('resize', render);

function midpoint() {
  const [a, b] = pointers.values();
  if (!b) return {x: a.clientX, y: a.clientY, distance: 1};
  return {
    x: (a.clientX + b.clientX) / 2, y: (a.clientY + b.clientY) / 2,
    distance: Math.max(1, Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY))
  };
}

view.onpointerdown = event => {
  view.setPointerCapture(event.pointerId);
  pointers.set(event.pointerId, event);
};
view.onpointermove = event => {
  if (!pointers.has(event.pointerId)) return;
  const start = midpoint();
  pointers.set(event.pointerId, event);
  const end = midpoint();
  x -= (end.x - start.x) / scale;
  y -= (end.y - start.y) / scale;
  if (end.distance !== start.distance) zoom(end.distance / start.distance, end);
  else render();
};
view.onpointerup = view.onpointercancel = view.onlostpointercapture = event => pointers.delete(event.pointerId);
view.onwheel = event => {
  event.preventDefault();
  zoom(Math.exp(-event.deltaY * .003), {x: event.clientX, y: event.clientY});
};
dialog.onkeydown = event => {
  const step = {ArrowUp: [0, -64], ArrowDown: [0, 64], ArrowLeft: [-64, 0], ArrowRight: [64, 0]}[event.key];
  if (!step) return;
  event.preventDefault();
  x += step[0];
  y += step[1];
  render();
};
