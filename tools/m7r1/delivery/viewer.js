'use strict';
const byId = (id) => document.getElementById(id);
const film = byId('film');
const link = byId('movie');
let active = byId('forward');
const play = byId('play');
for (const video of film.querySelectorAll('video')) {
  video.controls = false;
  video.onplay = video.onerror = () => {
    video.controls = true;
    if (video === active) play.hidden = true;
  };
}
play.hidden = false;

function start() {
  active.controls = true;
  play.hidden = true;
  active.play().catch(() => {}); // Keep native controls available for retry.
}
play.onclick = start;

for (const button of byId('directions').children) {
  button.onclick = () => {
    const next = byId(button.getAttribute('aria-controls'));
    if (next === active) return;
    active.pause();
    active.hidden = true;
    for (const option of button.parentNode.children)
      option.setAttribute('aria-pressed', String(option === button));
    active = next;
    active.hidden = false;
    play.hidden = active.controls;
    link.href = active.src;
    link.querySelector('bdi').textContent = link.dataset[active.id];
  };
}
async function landscape(element) {
  await element.requestFullscreen();
  try { await screen.orientation.lock('landscape'); } catch { /* Manual rotation */ }
}

const leave = byId('leave');
byId('expand').onclick = async () => {
  const clip = active;
  start();
  try {
    await landscape(clip);
  } catch {
    if (clip.webkitEnterFullscreen) {
      try { clip.webkitEnterFullscreen(); return; } catch { /* Embedded browsers */ }
    }
    film.classList.add('full');
    leave.hidden = false;
    leave.focus();
  }
};
leave.onclick = () => {
  film.classList.remove('full');
  leave.hidden = true;
  byId('expand').focus();
};
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && !leave.hidden) leave.click();
});

const box = byId('lightbox');
const view = byId('view');
const atlas = view.querySelector('img');
const reset = byId('reset');
const pointers = new Map();
let scale = 1, x = 0, y = 0;
let width = 0, height = 0;
let maxScale = 8;
function clamp(value, min, max) {
  return Math.min(Math.max(value, min), max);
}
function draw() {
  // Keep the whole picture centered at minimum zoom and all edges reachable at any zoom.
  const boundX = (width * scale - view.clientWidth) / 2;
  const boundY = (height * scale - view.clientHeight) / 2;
  x = boundX > 0 ? clamp(x, -2 * boundX, 0) : -boundX;
  y = boundY > 0 ? clamp(y, -2 * boundY, 0) : -boundY;
  atlas.style.transform = 'translate(' + x + 'px,' + y + 'px) scale(' + scale + ')';
  reset.textContent = Math.round(scale * 100) + '%';
}
function fit() {
  if (!box.open) return;
  pointers.clear();
  const ratio = atlas.getAttribute('width') / atlas.getAttribute('height');
  width = Math.min(view.clientWidth, view.clientHeight * ratio);
  height = width / ratio;
  maxScale = Math.max(8, atlas.getAttribute('width') / width * 2);
  atlas.style.width = width + 'px';
  scale = 1;
  draw();
}
function zoom(factor, center = {x: view.clientWidth / 2, y: view.clientHeight / 2}) {
  const next = clamp(scale * factor, 1, maxScale);
  x = center.x - (center.x - x) * next / scale;
  y = center.y - (center.y - y) * next / scale;
  scale = next;
  draw();
}
byId('open').onclick = event => {
  if (!box.showModal || event.metaKey || event.ctrlKey) return;
  event.preventDefault();
  box.showModal();
  fit();
  if (document.documentElement.requestFullscreen && !document.fullscreenElement)
    landscape(document.documentElement).catch(() => {});
};
byId('close').onclick = () => box.close();
box.onclose = () => {
  if (document.fullscreenElement === document.documentElement) document.exitFullscreen();
};
if (window.ResizeObserver) new ResizeObserver(fit).observe(view);
else window.addEventListener('resize', fit);
byId('in').onclick = () => zoom(1.5);
byId('out').onclick = () => zoom(1 / 1.5);
reset.onclick = fit;

function gesture() {
  const [a, b] = pointers.values();
  if (!b) return {x: a.clientX, y: a.clientY, span: 1};
  return {
    x: (a.clientX + b.clientX) / 2,
    y: (a.clientY + b.clientY) / 2,
    span: Math.max(1, Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY))
  };
}
view.onpointerdown = event => {
  view.setPointerCapture(event.pointerId);
  pointers.set(event.pointerId, event);
};
view.onpointermove = event => {
  if (!pointers.has(event.pointerId)) return;
  const before = gesture();
  pointers.set(event.pointerId, event);
  const after = gesture();
  x += after.x - before.x;
  y += after.y - before.y;
  zoom(after.span / before.span, {x: after.x - view.offsetLeft, y: after.y - view.offsetTop});
};
view.onlostpointercapture = event => pointers.delete(event.pointerId);
view.onwheel = event => {
  event.preventDefault();
  zoom(Math.exp(-event.deltaY * 0.003), {x: event.clientX - view.offsetLeft, y: event.clientY - view.offsetTop});
};
