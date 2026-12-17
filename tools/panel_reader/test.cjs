/**
 * Run with Node 20+ and jsdom 26 on NODE_PATH.
 * Uses generated data only. The DOM model does not test browser layout.
 */
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const fs = require('node:fs');
const {join} = require('node:path');
const {tmpdir} = require('node:os');
const {JSDOM} = require('jsdom');

const root = fs.mkdtempSync(join(tmpdir(), 'reader-'));
const source = join(root, 'input');
fs.mkdirSync(source);
const write = (name, value) => fs.writeFileSync(join(source, name), value);
const drawing = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 100">' +
  '<defs><rect id="r" width="10" height="12"/></defs><use href="#r" /></svg>';
const cards = ['01','02','03','04','05','06'].map(code => ({
  code, source: '测试 ' + code,
  first: 'A & B <script>probe</script>', play: '长文\n'.repeat(200),
  reading: code + '读后判断', decision: code + '取舍'
}));
const report = {cards, verdict: '测试\n第二行', version: 'revision', base: '04',
  core: '核心', brief: '问题', revision: '二创段落', response: '新旧'};
for (const row of cards) write(row.code + '.svg', drawing);
write('revision.svg', drawing.replace('200 100', '250 100'));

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
  const dest = join(output, 'dist', 'panel');
  const files = fs.readdirSync(source).filter(file => file.endsWith('.svg'));
  assert.deepEqual(fs.readdirSync(dest).sort(), [...files, 'index.html'].sort());
  for (const file of files)
    assert.deepEqual(fs.readFileSync(join(dest, file)), fs.readFileSync(join(source, file)));
  return fs.readFileSync(join(dest, 'index.html'), 'utf8');
}

async function test() {
  const html = run('both');
  const {window} = new JSDOM(html, {
    url: 'https://example.org/panel/#compare', runScripts: 'dangerously',
    beforeParse(window) {
      const {HTMLDialogElement, HTMLElement} = window;
      HTMLDialogElement.prototype.showModal = function() {this.open = true;};
      HTMLDialogElement.prototype.close = function() {this.open = false;};
      HTMLElement.prototype.setPointerCapture = () => {};
      Object.defineProperties(HTMLElement.prototype, {
        clientWidth: {get: () => 360}, clientHeight: {get: () => 624}
      });
    }
  });
  const find = selector => window.document.querySelector(selector);
  const all = selector => [...window.document.querySelectorAll(selector)];
  const click = selector => find(selector).click();
  const has = id => assert.equal(find('#raw').href, 'https://example.org/panel/' + id + '.svg');
  assert.equal(all('script').length, 1);
  assert.equal(find('#result p').textContent, report.verdict);
  for (const link of all('a[href^="#"]')) assert(find(link.hash));
  assert.equal(all('article').length, 6);
  for (const [i, article] of all('article').entries()) {
    const row = cards[i];
    assert(article.querySelector('h3').textContent.includes(row.source));
    assert.deepEqual([...article.querySelectorAll('p')].map(p => p.textContent),
      [row.decision, row.first, row.play, row.reading]);
  }
  click('#short');
  assert(all('.readings').every(node => node.hidden));
  click('#short');
  assert(all('.readings').every(node => !node.hidden));
  click('#compare .art');
  assert(find('dialog').open);
  has('04');
  assert.equal(find('#sheet').style.width, '360px');
  assert.equal(find('#sheet').style.top, '222px');
  click('#more');
  click('#swap');
  has('revision');
  assert.equal(find('#fit').textContent, '160%');
  assert.equal(find('#sheet').style.width, '576px');
  click('#swap');
  has('04');
  click('#fit');
  const view = find('#view');
  const point = (pointerId, clientX) => ({pointerId, clientX, clientY: 300});
  view.onpointerdown(point(1, 280));
  view.onpointerup(point(1, 100));
  has('revision');
  view.onpointerdown(point(1, 120));
  view.onpointerdown(point(2, 240));
  view.onpointermove(point(2, 300));
  assert.equal(find('#fit').textContent, '150%');
  view.onpointerup(point(1, 120));
  view.onpointerup(point(2, 300));
  const left = parseFloat(find('#sheet').style.left);
  view.onpointerdown(point(1, 120));
  view.onpointermove(point(1, 164));
  view.onpointerup(point(1, 164));
  assert(Math.abs(parseFloat(find('#sheet').style.left) - left - 44) < 0.001);
  click('#swap');
  assert(Math.abs(parseFloat(find('#sheet').style.left) - left - 44) < 0.001);
  click('#next');
  click('#next');
  has('05');
  assert(find('#swap').hidden);
  click('#full');
  assert(!find('#exit').hidden);
  click('#exit');
  const back = new Promise(resolve => window.addEventListener('popstate', resolve, {once:true}));
  click('#close');
  await back;
  assert(!find('dialog').open);
  assert.equal(window.location.hash, '#compare');
  window.close();
  fs.unlinkSync(join(source, 'revision.svg'));
  run('missing', false);
  Object.assign(report, {version: 'original', revision: '', response: ''});
  const original = new JSDOM(run('original'));
  assert.equal(original.window.document.querySelectorAll('figure').length, 1);
  Object.assign(report, {version: 'reject', base: '', core: '', brief: ''});
  const reject = new JSDOM(run('reject'));
  assert.equal(reject.window.document.querySelectorAll('#compare').length, 0);
  write('01.svg', drawing.replace('<defs>', '<script>bad()</script><defs>'));
  run('active', false);
  write('01.svg', drawing.replace('#r', 'https://example.org/'));
  run('remote', false);
  console.log('PASS: static files, text fidelity, DOM controls, gestures, alternatives and input checks');
}

test().finally(() => fs.rmSync(root, {recursive:true, force:true}));
