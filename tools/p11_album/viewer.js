'use strict';

const byId = id => document.getElementById(id);
const player = byId('player');
const takes = document.querySelectorAll('.takes a');
const modified = e => e.metaKey || e.ctrlKey || e.shiftKey || e.altKey;
const clamp = (v, min, max) => Math.max(min, Math.min(max, v));

const rates = byId('rates');
const jump = byId('jump');
const start = Number(jump.hash.slice(3));
rates.hidden = false;
function indicateRate() {
  for (const button of rates.children) {
    button.setAttribute('aria-pressed', Number(button.dataset.rate) === player.playbackRate);
  }
}
player.onratechange = indicateRate;
for (const button of rates.children) {
  button.onclick = () => {
    player.defaultPlaybackRate = player.playbackRate = Number(button.dataset.rate);
  };
}

function selectTake(take) {
  if (take.hasAttribute('aria-current')) return;
  player.pause();
  for (const item of takes) item.removeAttribute('aria-current');
  take.setAttribute('aria-current', 'true');
  player.poster = take.dataset.poster;
  player.src = byId('raw').href = take.href;
  player.setAttribute('aria-label', take.dataset.label);
  player.load();
}

for (const take of takes) {
  take.onclick = e => {
    if (modified(e)) return;
    e.preventDefault();
    selectTake(take);
    player.play().catch(() => {});
  };
}

// Set a single starting position. Native seeking, replay and ending remain
// untouched. A cold deep link cues the clip without requesting autoplay.
function cue(play) {
  selectTake(takes[1]);
  player.pause();
  player.preload = 'auto';
  player.currentTime = start;
  player.scrollIntoView({block: 'start'});
  if (play) player.play().catch(() => {});
}
jump.onclick = e => {
  if (modified(e)) return;
  e.preventDefault();
  cue(true);
};
function deepLink() {
  if (location.hash === '#transform') cue(false);
}
window.addEventListener('hashchange', deepLink);
deepLink();

const full = byId('full');
if ((document.fullscreenEnabled && player.requestFullscreen) || player.webkitEnterFullscreen) {
  full.hidden = false;
  full.onclick = async () => {
    player.play().catch(() => {});
    try {
      if (document.fullscreenEnabled) await player.requestFullscreen();
      else player.webkitEnterFullscreen();
    } catch {
      // iOS requires video metadata before it can enter full screen.
      if (!player.readyState && player.webkitEnterFullscreen) {
        player.addEventListener('loadedmetadata', () => {
          if (player.webkitSupportsFullscreen) player.webkitEnterFullscreen();
        }, { once: true });
      }
    }
  };
}

// A reel uses real links so even an unscripted copy can open every frame.
const reels = [...document.querySelectorAll('[data-route]')];
const dial = byId('dial');
const picture = byId('picture');
const still = byId('still');
const dialog = document.querySelector('dialog');
let reel, shots, index;
function show(i) {
  index = clamp(i, 0, shots.length - 1);
  const shot = shots[index];
  dial.value = index;
  const title = shot.textContent;
  dial.setAttribute('aria-valuetext', title);
  byId('prev').disabled = byId('earlier').disabled = index === 0;
  byId('next').disabled = byId('later').disabled = index === shots.length - 1;
  for (const link of shots) link.removeAttribute('aria-current');
  shot.setAttribute('aria-current', 'true');
  reel.scrollLeft = shot.offsetLeft - reel.offsetLeft + (shot.offsetWidth - reel.clientWidth) / 2;
  byId('caption').textContent = title;
  byId('position').textContent =
    (index + 1) + ' / ' + shots.length + '　' + (shot.dataset.frame / 60).toFixed(2) + ' 秒';
  picture.alt = reel.dataset.route + ' · ' + title;
  picture.src = still.href = byId('source').href = shot.href;
  if (dialog.open) loadSheet(still, true);
  for (const adjacent of [shots[index - 1], shots[index + 1]]) {
    if (adjacent) new Image().src = adjacent.href;
  }
}
for (const item of reels) {
  const button = document.createElement('button');
  button.textContent = item.dataset.route;
  byId('routes').append(button);
  button.onclick = () => {
    for (const tab of byId('routes').children) tab.setAttribute('aria-pressed', tab === button);
    for (const group of reels) group.hidden = group !== item;
    reel = item;
    shots = [...reel.children];
    dial.max = shots.length - 1;
    show(0);
  };
  [...item.children].forEach((anchor, i) => {
    anchor.onclick = e => {
      if (modified(e)) return;
      e.preventDefault();
      show(i);
    };
  });
}
byId('reels').className = 'ready';
byId('routes').firstElementChild.click();
byId('prev').onclick = byId('earlier').onclick = () => show(index - 1);
byId('next').onclick = byId('later').onclick = () => show(index + 1);
dial.oninput = () => show(dial.valueAsNumber);
document.querySelector('.scrub').hidden = false;
for (const pick of document.querySelectorAll('[data-pick]')) {
  pick.onclick = e => {
    if (modified(e) || !dialog.showModal) return;
    e.preventDefault();
    byId('routes').firstElementChild.click();
    show(shots.findIndex(s => s.dataset.frame === pick.dataset.pick));
    still.click();
  };
}

// Share the original p11_delivery viewer's anchored pan / pinch math across
// the panorama and stills. Keep the zoom point fixed when stepping a reel.
const stage = byId('stage');
const sheet = byId('sheet');
const pointers = new Map();
let x, y, scale, fit, maxScale, mode;

function draw() {
  if (!dialog.open || !sheet.naturalWidth || !stage.clientWidth || !stage.clientHeight) return;
  const w = sheet.naturalWidth, h = sheet.naturalHeight;
  const sw = stage.clientWidth, sh = stage.clientHeight;
  fit = Math.min(sw / w, sh / h);
  maxScale = Math.max(3, fit * 8);
  if (mode === 'fit') scale = fit;
  if (mode === 'fill') scale = Math.max(sw / w, sh / h);
  scale = clamp(scale, Math.min(1, fit), maxScale);
  const dx = Math.min(sw / scale, w) / 2, dy = Math.min(sh / scale, h) / 2;
  x = clamp(x, dx, w - dx);
  y = clamp(y, dy, h - dy);
  sheet.style.width = w + 'px';
  sheet.style.transform = 'translate(' + (sw / 2 - x * scale) + 'px,' +
    (sh / 2 - y * scale) + 'px) scale(' + scale + ')';
  byId('less').disabled = scale <= Math.min(1, fit);
  byId('more').disabled = scale >= maxScale;
}

function reset(next = 'fit') {
  x = sheet.naturalWidth / 2;
  y = sheet.naturalHeight / 2;
  mode = next;
  draw();
}

function loadSheet(link, stepping) {
  const frame = link === still;
  byId('earlier').hidden = byId('later').hidden = !frame;
  byId('direct').href = link.href;
  byId('reader-label').textContent = frame ? picture.alt : '平原全景';
  sheet.alt = link.firstElementChild.alt;
  sheet.onload = () => {
    if (stepping) draw();
    else reset(frame ? 'fit' : 'fill');
  };
  sheet.src = link.href;
}
if (dialog.showModal) {
  for (const link of [still, byId('open')]) {
    link.onclick = e => {
      if (modified(e)) return;
      e.preventDefault();
      player.pause();
      dialog.showModal();
      loadSheet(link, false);
    };
  }
}
dialog.onclose = () => pointers.clear();
byId('close').onclick = () => dialog.close();
byId('fit').onclick = () => reset();
byId('actual').onclick = () => { mode = 'free'; scale = 1; draw(); };
byId('less').onclick = () => move(1 / 1.6);
byId('more').onclick = () => move(1.6);
if (window.ResizeObserver) new ResizeObserver(draw).observe(stage);
else window.addEventListener('resize', draw);

function move(ratio, before, after = before) {
  if (!scale) return;
  const next = clamp(scale * ratio, Math.min(1, fit), maxScale);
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
