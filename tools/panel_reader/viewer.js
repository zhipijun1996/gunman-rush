'use strict';

const get = id => document.getElementById(id);
const short = get('short');
short.hidden = false;
short.onclick = () => {
  const compact = short.getAttribute('aria-pressed') !== 'true';
  short.setAttribute('aria-pressed', String(compact));
  for (const row of document.querySelectorAll('.readings')) row.hidden = compact;
};

const dialog = document.querySelector('dialog');
const base = dialog.dataset.base;
const links = [...document.querySelectorAll('.art')];
const drawings = new Map(links.map(link => [link.dataset.id, link]));
// Keep the six director numbers in order and put the variant beside its original.
const ids = [...drawings.keys()].filter(key => key !== 'revision').sort();
if (drawings.has('revision')) ids.splice(ids.indexOf(base) + 1, 0, 'revision');
const reader = get('reader'), view = get('view'), sheet = get('sheet');
const clamp = (n, low, high) => Math.max(low, Math.min(high, n));
const pointers = new Map();
let current, width, height, scale, x, y, swipe;

function render() {
  const dx = view.clientWidth - width * scale, dy = view.clientHeight - height * scale;
  x = dx > 0 ? dx / 2 : clamp(x, dx, 0);
  y = dy > 0 ? dy / 2 : clamp(y, dy, 0);
  // Resize the SVG itself so that magnification preserves vector detail.
  Object.assign(sheet.style, {
    width: width * scale + 'px', height: height * scale + 'px',
    left: x + 'px', top: y + 'px'
  });
  reader.classList.toggle('hints', scale === 1 && dy >= 100);
  get('fit').textContent = Math.round(scale * 100) + '%';
}

function size(keep = false) {
  if (!dialog.open || !view.clientWidth || !view.clientHeight) return;
  pointers.clear();
  swipe = null;
  const cx = view.clientWidth / 2, cy = view.clientHeight / 2;
  // The swap button preserves the relative centre even for different aspect ratios.
  const u = keep ? (cx - x) / (width * scale) : 0.5;
  const v = keep ? (cy - y) / (height * scale) : 0.5;
  const ratio = Number(drawings.get(current).dataset.ratio);
  width = Math.min(view.clientWidth, view.clientHeight * ratio);
  height = width / ratio;
  if (!keep) scale = 1;
  x = cx - u * width * scale;
  y = cy - v * height * scale;
  render();
}

function zoom(factor, cx = view.clientWidth / 2, cy = view.clientHeight / 2) {
  const next = clamp(scale * factor, 1, 12);
  x = cx - (cx - x) * next / scale;
  y = cy - (cy - y) * next / scale;
  scale = next;
  render();
}

function show(id, keep = false) {
  current = id;
  const link = drawings.get(id);
  sheet.src = get('raw').href = link.href;
  sheet.alt = link.querySelector('img').alt;
  get('number').textContent = sheet.alt.replace(' · ', '\n');
  get('swap').hidden = !drawings.has('revision') || (id !== 'revision' && id !== base);
  get('swap').textContent = id === 'revision' ? '看原案 ' + base : '看二创';
  if (!dialog.open) dialog.showModal();
  size(keep);
}

function route() {
  const id = location.hash.slice(1);
  if (drawings.has(id)) show(id);
  else if (dialog.open) {
    exitFull();
    dialog.close();
  }
}

function change(id, keep = false) {
  history.replaceState(history.state, '', '#' + id);
  show(id, keep);
}

function step(by) {
  change(ids[(ids.indexOf(current) + by + ids.length) % ids.length]);
}

function closeReader() {
  if (history.state?.panel) history.back();
  else {
    history.replaceState(null, '', location.pathname + location.search);
    route();
  }
}

async function full() {
  reader.classList.add('full');
  get('exit').hidden = false;
  size();
  try {
    await document.documentElement.requestFullscreen();
    if (reader.classList.contains('full')) await screen.orientation.lock('landscape');
  } catch { /* The edge-to-edge mode also works with manual rotation. */ }
}

function exitFull() {
  if (!reader.classList.contains('full')) return;
  reader.classList.remove('full');
  get('exit').hidden = true;
  if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
  size();
}

document.addEventListener('fullscreenchange', () => {
  if (!document.fullscreenElement) exitFull();
});
dialog.oncancel = event => {
  event.preventDefault();
  if (reader.classList.contains('full')) exitFull();
  else closeReader();
};

if (dialog.showModal) {
  for (const link of links) link.onclick = event => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    history.pushState({panel: true}, '', '#' + link.dataset.id);
    route();
  };
  window.addEventListener('popstate', route);
  route();
}
get('swap').onclick = () => change(current === base ? 'revision' : base, true);
get('close').onclick = closeReader;
get('prev').onclick = () => step(-1);
get('next').onclick = () => step(1);
get('full').onclick = full;
get('exit').onclick = exitFull;
get('fit').onclick = () => size();
get('less').onclick = () => zoom(1 / 1.6);
get('more').onclick = () => zoom(1.6);
if (window.ResizeObserver) new ResizeObserver(() => size()).observe(view);
else window.addEventListener('resize', () => size());
dialog.onkeydown = event => {
  if (event.key === 'ArrowLeft') step(-1);
  if (event.key === 'ArrowRight') step(1);
};

function midpoint() {
  const [a, b] = pointers.values();
  if (!b) return {x: a.clientX, y: a.clientY, d: 1};
  return {
    x: (a.clientX + b.clientX) / 2, y: (a.clientY + b.clientY) / 2,
    d: Math.max(1, Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY))
  };
}

view.onpointerdown = event => {
  view.setPointerCapture(event.pointerId);
  pointers.set(event.pointerId, event);
  swipe = scale === 1 && pointers.size === 1 ? event : null;
};
view.onpointermove = event => {
  if (!pointers.has(event.pointerId)) return;
  const start = midpoint();
  pointers.set(event.pointerId, event);
  const end = midpoint(), rect = view.getBoundingClientRect();
  x += end.x - start.x;
  y += end.y - start.y;
  zoom(end.d / start.d, end.x - rect.left, end.y - rect.top);
};
view.onpointerup = event => {
  if (pointers.has(event.pointerId) && swipe && scale === 1) {
    const dx = event.clientX - swipe.clientX;
    if (Math.abs(dx) > Math.max(56, Math.abs(event.clientY - swipe.clientY) * 2))
      step(dx < 0 ? 1 : -1);
  }
  pointers.delete(event.pointerId);
};
view.onpointercancel = view.onlostpointercapture = event => pointers.delete(event.pointerId);
view.onwheel = event => {
  event.preventDefault();
  const rect = view.getBoundingClientRect();
  zoom(Math.exp(-event.deltaY * .003), event.clientX - rect.left, event.clientY - rect.top);
};
view.ondblclick = event => {
  const rect = view.getBoundingClientRect();
  if (scale > 1) size();
  else zoom(2.5, event.clientX - rect.left, event.clientY - rect.top);
};
