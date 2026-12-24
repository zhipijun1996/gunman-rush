#!/usr/bin/env node
// Check a local package using system Chromium and Playwright mobile emulation.
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { chromium } = require('playwright');

const out = path.resolve(process.argv[2]);
const site = path.join(out, 'dist', 'r1');
const manifest = JSON.parse(fs.readFileSync(path.join(out, 'manifest.json')));
const sha = file => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const types = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript',
  '.mp4': 'video/mp4', '.png': 'image/png', '.jpg': 'image/jpeg' };

function serve(req, res) {
  const name = req.url === '/r1/' ? 'index.html' : req.url.slice(4);
  if (!req.url.startsWith('/r1/') || !Object.hasOwn(manifest.files, name))
    return res.writeHead(404).end();
  const size = manifest.files[name].bytes;
  const range = /^bytes=(\d+)-(\d*)$/.exec(req.headers.range);
  const start = range ? Number(range[1]) : 0;
  const end = range && range[2] ? Number(range[2]) : size - 1;
  if (range) res.setHeader('Content-Range', `bytes ${start}-${end}/${size}`);
  res.writeHead(range ? 206 : 200, { 'Content-Type': types[path.extname(name)],
    'Content-Length': end - start + 1, 'Accept-Ranges': 'bytes' });
  fs.createReadStream(path.join(site, name), { start, end }).pipe(res);
}

async function verify(browser, origin) {
  const page = await browser.newPage({ isMobile: true, hasTouch: true,
    viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('response', response => {
    if (response.status() >= 400) errors.push(response.url());
  });
  page.setDefaultTimeout(8000);
  await page.goto(origin + '/r1/');
  assert.equal(await page.locator('code').getAttribute('title'), manifest.stage);
  assert.equal(await page.locator('details[open]').count(), 0);
  const shot = name => page.screenshot({ path: path.join(out, name + '.png'),
    scale: 'css', fullPage: name !== 'landscape' });
  await page.waitForFunction(() => document.querySelector('#open img').naturalWidth > 0);
  await shot('portrait');
  for (const [width, height] of [[320, 568], [844, 390], [390, 844]]) {
    await page.setViewportSize({ width, height });
    assert(await page.evaluate(() => document.body.scrollWidth <= innerWidth));
  }
  for (const [id, route] of [['forward', 'P11'], ['back', 'P11_back']]) {
    await page.tap(`[aria-controls="${id}"]`);
    const clip = page.locator('video:visible');
    assert.equal(await clip.getAttribute('id'), id);
    assert.equal(await clip.getAttribute('src'), manifest.capture[route].delivered);
    assert((await page.locator('#movie').getAttribute('href')).endsWith(manifest.capture[route].delivered));
    if (id === 'forward') {
      await page.tap('#play');
      await page.waitForFunction(() => document.querySelector('#forward').currentTime > .05);
      await clip.evaluate(el => el.pause());
      assert(await clip.evaluate(el => el.controls));
    }
    await page.tap('#expand');
    await page.waitForFunction(() => document.fullscreenElement || !document.querySelector('#leave').hidden);
    await page.waitForFunction(id => document.getElementById(id).currentTime > .05, id);
    const duration = await clip.evaluate(video => {
      video.pause();
      video.currentTime = video.duration - 0.2;
      return video.duration;
    });
    await page.waitForFunction(id => {
      const video = document.getElementById(id);
      return !video.seeking && video.readyState >= 2 && video.playbackRate === 1;
    }, id);
    console.log(route, duration, 'seconds, played and seeked');
    await page.evaluate(() => document.fullscreenElement ?
      document.exitFullscreen() : document.querySelector('#leave').click());
  }
  const [download] = await Promise.all([page.waitForEvent('download'), page.tap('a[download]:visible')]);
  assert.equal(sha(await download.path()), manifest.capture.atlas.sha256);
  await page.tap('#open');
  await page.waitForSelector('dialog[open]');
  await page.setViewportSize({ width: 844, height: 390 });
  await page.waitForFunction(() => document.querySelector('#view img').clientWidth > 390);
  await shot('landscape');
  const cdp = await page.context().newCDPSession(page);
  const touch = (type, xs) => cdp.send('Input.dispatchTouchEvent', {
    type, touchPoints: xs.map((x, id) => ({ x, y: 182, id: id + 1 })) });
  await touch('touchStart', [345, 465]);
  await page.waitForTimeout(80);
  await touch('touchMove', [200, 610]);
  await page.waitForTimeout(80);
  await touch('touchEnd', []);
  await page.waitForFunction(() => parseInt(document.querySelector('#reset').textContent) > 150);
  const position = () => page.locator('#view img').evaluate(el => el.getBoundingClientRect().x);
  const before = await position();
  await touch('touchStart', [480]);
  await page.waitForTimeout(80);
  await touch('touchMove', [350]);
  await page.waitForTimeout(80);
  await touch('touchEnd', []);
  assert((await position()) < before);
  // Chromium suppresses synthetic clicks immediately after a fast swipe.
  await page.waitForTimeout(500);
  await page.tap('#reset');
  await page.waitForFunction(() => document.querySelector('#reset').textContent === '100%');
  assert.equal(await page.locator('#reset').textContent(), '100%');
  await page.tap('#close');
  await page.waitForFunction(() => !document.fullscreenElement && !document.querySelector('dialog').open);
  await page.tap('main > details summary');
  assert(await page.isVisible('main > details p'));
  assert.deepEqual(errors, []);
  console.log('PASS', manifest.stage, 'mobile Chromium emulation', browser.version());
}

async function main() {
  assert.deepEqual(fs.readdirSync(site).sort(), Object.keys(manifest.files).sort());
  for (const [name, entry] of Object.entries(manifest.files)) {
    const file = path.join(site, name);
    assert.equal(sha(file), entry.sha256);
    assert.equal(fs.statSync(file).size, entry.bytes);
    assert(entry.bytes < 23 * 1024 ** 2);
  }
  const server = http.createServer(serve);
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  let browser;
  try {
    browser = await chromium.launch({ executablePath: process.env.CHROMIUM || '/usr/bin/chromium' });
    await verify(browser, 'http://127.0.0.1:' + server.address().port);
  } finally {
    if (browser) await browser.close();
    server.close();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
