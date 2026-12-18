// Exercise DOM callbacks in a lightweight stub. This does not test a browser or codec.
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const el = () => ({
  setAttribute(name, value) { this[name] = value; },
  hasAttribute(name) { return name in this; },
  removeAttribute(name) { delete this[name]; }
});
const takes = JSON.parse(process.argv[3]).map(t => ({
  ...el(), ...t, dataset: { label: t['data-label'], poster: t['data-poster'], timing: t['data-timing'] }
}));
let plays = 0;
const player = {
  ...el(), play() { plays++; return Promise.resolve(); }, pause() {}, load() {}
};
const dialog = { showModal() { this.open = true; }, close() { this.open = false; this.onclose(); } };
const stage = {
  clientWidth: 375, clientHeight: 660, setPointerCapture() {},
  getBoundingClientRect() { return {left: 0, top: 0, width: this.clientWidth, height: this.clientHeight}; }
};
const sheet = { naturalWidth: 4600, naturalHeight: 700, style: {} };
const elements = { player, sheet, stage };
const document = {
  getElementById(id) { return elements[id] ??= el(); },
  querySelector() { return dialog; },
  querySelectorAll() { return takes; }
};
let resize;
const window = { addEventListener(event, handler) { if (event === 'resize') resize = handler; } };
vm.runInNewContext(fs.readFileSync(process.argv[2], 'utf8'), { document, window });
const click = { preventDefault() {} };
assert.equal(plays, 0);
for (const take of [...takes.slice(1), takes[0]]) {
  take.onclick(click);
  assert.equal(player.src, take.href);
  assert.equal(player.poster, take.dataset.poster);
  assert.equal(elements.raw.href, take.href);
  assert.equal(elements.still.href, take.dataset.poster);
  assert.equal(elements.timing.textContent, take.dataset.timing);
  assert.equal(takes.filter(t => t['aria-current']).length, 1);
}
assert.equal(plays, 4);
elements.open.onclick(click);
const transform = () => sheet.style.transform.match(/-?[\d.]+/g).map(Number);
assert.ok(Math.abs(transform()[2] * 4600 - 375) < .01);
const pointer = (id, x) => ({button: 0, pointerId: id, clientX: x, clientY: 330});
stage.onpointerdown(pointer(1, 100));
stage.onpointerdown(pointer(2, 200));
stage.onpointermove(pointer(2, 300));
assert.ok(Math.abs(transform()[2] * 4600 - 750) < .01);
stage.onpointerup(pointer(2, 300));
const left = transform()[0];
stage.onpointermove(pointer(1, 60));
assert.ok(Math.abs(transform()[0] - left + 40) < .01);
stage.onpointercancel(pointer(1, 60));
elements.fit.onclick();
stage.clientWidth = 812;
stage.clientHeight = 260;
resize();
assert.ok(Math.abs(transform()[2] * 4600 - 812) < .01);
elements.fill.onclick();
assert.ok(Math.abs(transform()[2] * 700 - 260) < .01);
elements.close.onclick();
assert.equal(dialog.open, false);
