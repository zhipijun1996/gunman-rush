'use strict';

const byId = id => document.getElementById(id);
const player = byId('player');
const takes = document.querySelectorAll('.takes a');
const modified = e => e.metaKey || e.ctrlKey || e.shiftKey || e.altKey;

// All four links remain usable as independent MP4s without scripting.
for (const take of takes) {
  take.onclick = e => {
    if (modified(e)) return;
    e.preventDefault();
    if (!take.hasAttribute('aria-current')) {
      player.pause();
      for (const item of takes) item.removeAttribute('aria-current');
      take.setAttribute('aria-current', 'true');
      player.poster = byId('still').href = take.dataset.poster;
      player.src = byId('raw').href = take.href;
      player.setAttribute('aria-label', take.dataset.label);
      byId('timing').textContent = take.dataset.timing;
      player.load();
    }
    // Only a deliberate selection starts playback. Keep native controls on denial.
    player.play().catch(() => {});
  };
}

const dialog = document.querySelector('dialog');
const stage = byId('stage');
const sheet = byId('sheet');
const pointers = new Map();
const clamp = (v, min, max) => Math.max(min, Math.min(max, v));
let x, y, scale, fit, maxScale, mode;

function draw() {
  if (!dialog.open || !sheet.naturalWidth || !stage.clientWidth || !stage.clientHeight) return;
  const w = sheet.naturalWidth, h = sheet.naturalHeight;
  const sw = stage.clientWidth, sh = stage.clientHeight;
  fit = Math.min(sw / w, sh / h);
  const fill = Math.max(sw / w, sh / h);
  maxScale = Math.max(2, fit * 8, fill);
  if (mode === 'fit') scale = fit;
  if (mode === 'fill') scale = fill;
  scale = clamp(scale, fit, maxScale);
  // Keep the same point on the map centred through a change in orientation.
  const dx = Math.min(sw / scale, w) / 2, dy = Math.min(sh / scale, h) / 2;
  x = clamp(x, dx, w - dx);
  y = clamp(y, dy, h - dy);
  sheet.style.width = w + 'px';
  sheet.style.transform = 'translate(' + (sw / 2 - x * scale) + 'px,' +
    (sh / 2 - y * scale) + 'px) scale(' + scale + ')';
  byId('less').disabled = scale <= fit;
  byId('more').disabled = scale >= maxScale;
}

function reset() {
  x = sheet.naturalWidth / 2;
  y = sheet.naturalHeight / 2;
  mode = 'fit';
  draw();
}

function move(ratio, before, after = before) {
  if (!scale) return;
  const next = clamp(scale * ratio, fit, maxScale);
  if (before) {
    const box = stage.getBoundingClientRect();
    const cx = box.left + box.width / 2, cy = box.top + box.height / 2;
    x += (before.x - cx) / scale - (after.x - cx) / next;
    y += (before.y - cy) / scale - (after.y - cy) / next;
  }
  if (next !== scale) mode = next === fit ? 'fit' : 'free';
  scale = next;
  draw();
}

function centre() {
  const [a, b = a] = pointers.values();
  return {
    x: (a.clientX + b.clientX) / 2, y: (a.clientY + b.clientY) / 2,
    distance: Math.max(1, Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY))
  };
}

if (dialog.showModal) {
  byId('help').hidden = false;
  byId('open').onclick = e => {
    if (modified(e) || !sheet.naturalWidth) return;
    e.preventDefault();
    player.pause();
    dialog.showModal();
    reset();
  };
}
dialog.onclose = () => pointers.clear();
byId('close').onclick = () => dialog.close();
byId('fit').onclick = reset;
byId('fill').onclick = () => { mode = 'fill'; draw(); };
byId('less').onclick = () => move(1 / 1.6);
byId('more').onclick = () => move(1.6);
if (window.ResizeObserver) new ResizeObserver(draw).observe(stage);
else window.addEventListener('resize', draw);

stage.onpointerdown = e => {
  if (e.button !== 0 || pointers.size >= 2) return;
  stage.setPointerCapture(e.pointerId);
  pointers.set(e.pointerId, e);
};
stage.onpointermove = e => {
  if (!pointers.has(e.pointerId)) return;
  const before = centre();
  pointers.set(e.pointerId, e);
  const after = centre();
  move(after.distance / before.distance, before, after);
};
stage.onpointerup = stage.onpointercancel = stage.onlostpointercapture =
  e => pointers.delete(e.pointerId);
stage.onwheel = e => {
  e.preventDefault();
  move(Math.exp(-e.deltaY * 0.003), { x: e.clientX, y: e.clientY });
};
dialog.onkeydown = e => {
  const step = { ArrowUp: [0, -64], ArrowDown: [0, 64], ArrowLeft: [-64, 0], ArrowRight: [64, 0] }[e.key];
  if (!step || !scale) return;
  e.preventDefault();
  x += step[0] / scale;
  y += step[1] / scale;
  draw();
};
