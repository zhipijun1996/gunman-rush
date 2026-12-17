'use strict';
const el = id => document.getElementById(id);
const cards = [...document.querySelectorAll('.card')];
const pages = [...document.querySelectorAll('article')];
const dialog = document.querySelector('dialog');
const reader = el('reader'), view = el('view'), sheet = el('sheet');
const pointers = new Map();
const clamp = (n, min, max) => Math.max(min, Math.min(max, n));
let current = 0, width, height, scale, x, y, swipe;

function render() {
  const dx = view.clientWidth - width * scale, dy = view.clientHeight - height * scale;
  x = dx > 0 ? dx / 2 : clamp(x, dx, 0);
  y = dy > 0 ? dy / 2 : clamp(y, dy, 0);
  // Resize the SVG itself to preserve vector detail as the view grows.
  Object.assign(sheet.style, {width: width * scale + 'px', height: height * scale + 'px',
    left: x + 'px', top: y + 'px'});
  reader.classList.toggle('zoomed', scale > 1);
  el('fit').textContent = Math.round(scale * 100) + '%';
}
function fit() {
  if (!dialog.open || !view.clientWidth || !view.clientHeight) return;
  pointers.clear();
  const ratio = Number(cards[current].dataset.ratio);
  width = Math.min(view.clientWidth, view.clientHeight * ratio);
  height = width / ratio;
  // Only place the gesture hint in unused space below the image.
  reader.classList.toggle('has-space', view.clientHeight - height >= 88);
  scale = 1;
  x = y = 0;
  render();
}
function zoom(factor, cx = view.clientWidth / 2, cy = view.clientHeight / 2) {
  const next = clamp(scale * factor, 1, 12);
  x = cx - (cx - x) * next / scale;
  y = cy - (cy - y) * next / scale;
  scale = next;
  render();
}
function notes(open) {
  el('notes').hidden = !open;
  reader.classList.toggle('reading', open);
  el('read').setAttribute('aria-expanded', String(open));
  el('read').querySelector('span').textContent = open ? '收说明' : '看说明';
  el('notes').scrollTop = 0;
}
function show(index) {
  current = (index + cards.length) % cards.length;
  const card = cards[current];
  sheet.src = el('raw').href = card.href;
  sheet.alt = card.querySelector('img').alt;
  const label = card.querySelector('small');
  if (label) el('number').className = label.parentNode.className;
  el('number').textContent = card.dataset.id + (label ? '\n' + label.textContent : ' / 04');
  pages.forEach((page, i) => page.hidden = i !== current);
  notes(false);
  if (!dialog.open) dialog.showModal();
  fit();
}
function route() {
  const index = cards.findIndex(card => '#' + card.dataset.id === location.hash);
  if (index < 0) {
    if (dialog.open) {
      exitFull();
      dialog.close();
      cards[current].focus();
    }
    return;
  }
  show(index);
}
function step(by) {
  show(current + by);
  history.replaceState(history.state, '', '#' + cards[current].dataset.id);
}
function closeReader() {
  if (history.state?.overview) history.back();
  else {
    history.replaceState(null, '', location.pathname + location.search);
    route();
  }
}
async function full() {
  reader.classList.add('full');
  el('exit').hidden = false;
  fit();
  try {
    await document.documentElement.requestFullscreen();
    if (reader.classList.contains('full')) await screen.orientation.lock('landscape');
  } catch { /* Use the edge-to-edge viewer and allow manual rotation. */ }
}
function exitFull() {
  if (!reader.classList.contains('full')) return;
  reader.classList.remove('full');
  el('exit').hidden = true;
  if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
  fit();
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
  for (const card of cards) card.onclick = event => {
    if (event.metaKey || event.ctrlKey || event.shiftKey) return;
    event.preventDefault();
    history.pushState({overview: true}, '', '#' + card.dataset.id);
    route();
  };
  window.addEventListener('popstate', route);
  route();
}
el('home').onclick = closeReader;
el('prev').onclick = () => step(-1);
el('next').onclick = () => step(1);
el('read').onclick = () => notes(el('notes').hidden);
el('full').onclick = full;
el('exit').onclick = exitFull;
el('fit').onclick = fit;
el('less').onclick = () => zoom(1 / 1.6);
el('more').onclick = () => zoom(1.6);
if (window.ResizeObserver) new ResizeObserver(fit).observe(view);
else window.addEventListener('resize', fit);
dialog.onkeydown = e => {
  if (e.key === 'ArrowLeft') step(-1);
  if (e.key === 'ArrowRight') step(1);
};

function midpoint() {
  const [a, b] = pointers.values();
  if (!b) return {x: a.clientX, y: a.clientY, d: 1};
  return {x: (a.clientX + b.clientX) / 2, y: (a.clientY + b.clientY) / 2,
    d: Math.max(1, Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY))};
}
view.onpointerdown = e => {
  view.setPointerCapture(e.pointerId);
  pointers.set(e.pointerId, e);
  swipe = scale === 1 && pointers.size === 1 ? e : null;
};
view.onpointermove = e => {
  if (!pointers.has(e.pointerId)) return;
  const start = midpoint();
  pointers.set(e.pointerId, e);
  const end = midpoint(), rect = view.getBoundingClientRect();
  x += end.x - start.x;
  y += end.y - start.y;
  zoom(end.d / start.d, end.x - rect.left, end.y - rect.top);
};
view.onpointerup = e => {
  if (pointers.has(e.pointerId) && swipe && scale === 1) {
    const dx = e.clientX - swipe.clientX;
    if (Math.abs(dx) > Math.max(56, Math.abs(e.clientY - swipe.clientY) * 2))
      step(dx < 0 ? 1 : -1);
  }
  pointers.delete(e.pointerId);
};
view.onlostpointercapture = e => pointers.delete(e.pointerId);
view.onwheel = e => {
  e.preventDefault();
  const rect = view.getBoundingClientRect();
  zoom(Math.exp(-e.deltaY * .003), e.clientX - rect.left, e.clientY - rect.top);
};
view.ondblclick = e => {
  const rect = view.getBoundingClientRect();
  if (scale > 1) fit();
  else zoom(2.5, e.clientX - rect.left, e.clientY - rect.top);
};
