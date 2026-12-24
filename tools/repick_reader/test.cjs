// Run with jsdom on NODE_PATH. Synthetic data and simulated DOM geometry only.
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const fs = require('node:fs');
const {join} = require('node:path');
const {JSDOM} = require('jsdom');
const root = fs.mkdtempSync(join(require('node:os').tmpdir(), 'repick-'));
const source = join(root, 'input');
fs.mkdirSync(source);
const write = (name, value) => fs.writeFileSync(join(source, name), value);
const drawing = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 3400 1175"><path d="M0 0h100"/></svg>';
const report = {
  code: 'XX', source: '手机 YY', brief: '提问', rationale: '思路', original: '原案\n原文',
  revision: '二创原文', verdict: 'A & B <script>probe</script>',
  comparison: '评\n'.repeat(300), audit: '独审', version: 'revision'
};

function run(name, valid = true) {
  const output = join(root, name);
  write('report.json', JSON.stringify(report));
  const {status, stderr} = spawnSync('python3', [join(__dirname, 'pack.py'), source, output]);
  if (!valid) {
    assert.notEqual(status, 0);
    assert(!fs.existsSync(output));
    return;
  }
  assert.equal(status, 0, stderr.toString());
  const dest = join(output, 'dist', 'repick');
  assert.deepEqual(fs.readdirSync(dest).sort(), ['index.html', 'original.svg', 'revision.svg']);
  for (const file of ['original.svg', 'revision.svg'])
    assert.deepEqual(fs.readFileSync(join(dest, file)), fs.readFileSync(join(source, file)));
  return fs.readFileSync(join(dest, 'index.html'), 'utf8');
}

function test() {
  write('original.svg', drawing);
  write('revision.svg', drawing.replace('h100', 'h200'));
  let width = 360, height = 610;
  const {window} = new JSDOM(run('ok'), {
    url: 'https://example.org/repick/#compare', runScripts: 'dangerously',
    beforeParse({HTMLDialogElement, HTMLElement}) {
      HTMLDialogElement.prototype.showModal = function() {this.open = true;};
      HTMLDialogElement.prototype.close = function() {this.open = false;};
      HTMLElement.prototype.setPointerCapture = () => {};
      Object.defineProperties(HTMLElement.prototype, {
        clientWidth: {get: () => width}, clientHeight: {get: () => height}
      });
    }
  });
  const find = selector => window.document.querySelector(selector);
  const click = selector => find(selector).click();
  const sheet = find('#sheet'), view = find('#view');
  const point = (clientX, clientY, pointerId = 1) => ({clientX, clientY, pointerId});
  const box = () => {
    const scale = parseFloat(sheet.style.width) / 3400;
    return [sheet.style.left, sheet.style.top, view.style.width, view.style.height]
      .map((v, i) => Math.round(parseFloat(v) * (i < 2 ? -1 : 1) / scale) || 0);
  };
  const drag = (x, y) => {
    view.onpointerdown(point(0, 0));
    view.onpointermove(point(x, y));
    view.onpointerup(point(x, y));
  };
  assert.equal(window.document.querySelectorAll('script').length, 1);
  for (const key of ['code', 'source', 'brief', 'rationale', 'original', 'revision', 'verdict', 'comparison', 'audit'])
    assert(find('main').textContent.includes(report[key]) || find('header').textContent.includes(report[key]));
  assert(find('#decision') && find('#compare') && find('a[href="../panel/#cases"]'));
  click('#start');
  assert(find('dialog').open);
  assert.deepEqual(box(), [2600, 525, 800, 450]);
  drag(90, -45);
  assert.deepEqual(box(), [2400, 625, 800, 450]);
  click('#revision');
  assert(sheet.src.endsWith('/revision.svg'));
  assert.deepEqual(box(), [2400, 625, 800, 450]);
  width = 844; height = 220;
  window.dispatchEvent(new window.Event('resize'));
  assert.deepEqual(box(), [2400, 625, 800, 450]);
  drag(5000, -2200);
  assert.deepEqual(box(), [0, 725, 800, 450]);
  drag(-5000, 2200);
  assert.deepEqual(box(), [2600, 0, 800, 450]);
  click('#crop');
  assert.deepEqual(box(), [2600, 525, 800, 450]);
  click('#close');
  assert(!find('dialog').open);
  click('[data-id="revision"]');
  assert(sheet.src.endsWith('/revision.svg'));
  click('#more');
  drag(12, 24);
  const geometry = sheet.style.cssText;
  click('#original');
  assert(sheet.src.endsWith('/original.svg'));
  assert.equal(sheet.style.cssText, geometry);
  click('#fit');
  view.onpointerdown(point(120, 100));
  view.onpointerdown(point(220, 100, 2));
  view.onpointermove(point(320, 100, 2));
  assert(find('#hint').textContent.includes('200%'));
  window.close();

  for (const version of ['reject', 'revise', 'original']) {
    report.version = version;
    run(version);
  }
  report.version = 'bad';
  run('bad', false);
  report.version = 'revision';
  write('original.svg', drawing.replace('3400', '3500'));
  run('bounds', false);
  write('original.svg', drawing.replace('<path', '<script/> <path'));
  run('script', false);
  write('original.svg', drawing.replace('<path', '<image href="https://example.org/"/> <path'));
  run('remote', false);
  write('original.svg', drawing);
  write('private.txt', 'ignore');
  run('extra', false);
  console.log('PASS: package, text, DOM controls, crop bounds, gestures, versions and validation');
}

try { test(); } finally { fs.rmSync(root, {recursive:true, force:true}); }
