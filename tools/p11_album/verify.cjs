// Offline smoke test. No server, deployment, or device claims.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { join, resolve } = require('node:path');
const origin = 'https://album.invalid/';
const fs = require('node:fs');

const root = resolve(process.argv[2]);
const report = JSON.parse(fs.readFileSync(process.argv[3]));
const files = fs.readdirSync(root).sort();
assert.deepEqual(files, Object.keys(report.sha256).sort());
for (const name of files) {
  assert.match(name, /^(index\.html|viewer\.js|screen\.css|panorama\.png|(ride|low|back)-\d+\.webp|(film|together|return|hollow)\.(mp4|jpg))$/);
  const bytes = fs.readFileSync(join(root, name));
  assert.equal(createHash('sha256').update(bytes).digest('hex'), report.sha256[name], name);
}

async function test(browser) {
  const p = await browser.newPage({
    viewport: {width: 390, height: 844}, isMobile: true, hasTouch: true, locale: 'zh-CN'
  });
  p.setDefaultTimeout(15000);
  const errors = [];
  p.on('pageerror', error => errors.push(String(error)));
  // Fulfil every request in memory. No remote access or listening port.
  await p.route('**/*', async route => {
    const req = route.request();
    const name = new URL(req.url()).pathname.slice(1);
    if (!req.url().startsWith(origin) || !files.includes(name)) {
      errors.push(req.url());
      return route.abort();
    }
    const path = join(root, name);
    if (name.endsWith('.mp4') && req.headers().range) {
      const bytes = fs.readFileSync(path);
      const [, first, last] = req.headers().range.match(/^bytes=(\d+)-(\d*)$/);
      const end = Math.min(bytes.length - 1, last ? Number(last) : bytes.length - 1);
      return route.fulfill({
        status: 206, contentType: 'video/mp4', body: bytes.subarray(Number(first), end + 1),
        headers: {'accept-ranges': 'bytes', 'content-range': 'bytes ' + first + '-' + end + '/' + bytes.length}
      });
    }
    return route.fulfill({path});
  });
  await p.goto(origin + 'index.html');
  const okWidth = () => p.evaluate(() => document.documentElement.scrollWidth <= innerWidth);
  const click = selector => p.locator(selector).click();
  const loaded = id => p.waitForFunction(id => {
    const img = document.getElementById(id);
    return img.complete && img.naturalWidth > 0;
  }, id);
  const scale = () => p.evaluate(() => new DOMMatrix(getComputedStyle(document.querySelector('#sheet')).transform).a);
  const snap = async name => {
    if (process.argv[4]) await p.screenshot({path: join(process.argv[4], name + '.png'), fullPage: true});
  };
  assert(await okWidth());
  await p.locator('video').evaluate(v => {
    const poster = new Image();
    poster.src = v.poster;
    return poster.decode();
  });
  await snap('phone');
  assert.equal(await p.locator('video').evaluate(v => v.paused && v.controls && v.playsInline), true);
  for (const [index, name] of Object.keys(report.videos).entries()) {
    await p.locator('.takes a').nth(index).click();
    await p.waitForFunction(name => {
      const v = document.querySelector('video');
      return v.currentSrc.includes('/' + name + '.mp4') && v.currentTime > .08 && v.playbackRate === 1 &&
        v.videoWidth === 800 && v.videoHeight === 450 && v.src === document.querySelector('#raw').href;
    }, name);
  }
  for (const rate of [0.5, 0.25, 1]) {
    await click('[data-rate="' + rate + '"]');
    await p.waitForFunction(rate => {
      const v = document.querySelector('video');
      return v.playbackRate === rate && !v.paused &&
        document.querySelector('[data-rate][aria-pressed=true]').dataset.rate === String(rate);
    }, rate);
  }
  await click('[data-rate="0.25"]');
  await click('#jump');
  await p.waitForFunction(() => {
    const v = document.querySelector('video');
    return !v.paused && v.playbackRate === .25 && v.currentSrc.includes('together.mp4')
      && v.currentTime > 1.92 && v.currentTime < 2.6 && !v.loop;
  });
  await click('[data-rate="1"]');
  await click('#full');
  await p.waitForFunction(() => document.fullscreenElement === document.querySelector('video'));
  await p.evaluate(() => document.exitFullscreen());
  for (const pick of await p.locator('[data-pick]').all()) {
    await pick.click();
    await loaded('sheet');
    assert.equal(await p.locator('#direct').getAttribute('href'), await pick.evaluate(el => el.href));
    await click('#close');
  }
  await click('#open');
  await loaded('sheet');
  assert(await p.locator('video').evaluate(v => v.paused));
  assert(await scale() > .4);
  const start = await p.locator('#sheet').boundingBox();
  await p.mouse.move(300, 320);
  await p.mouse.down();
  await p.mouse.move(120, 320);
  await p.mouse.up();
  assert((await p.locator('#sheet').boundingBox()).x < start.x - 175);
  await click('#fit');
  assert(Math.abs(await scale() - 390 / 3400) < .001);
  await click('#actual');
  assert.equal(await scale(), 1);
  const cdp = await p.context().newCDPSession(p);
  const touch = (type, ...xs) => cdp.send('Input.dispatchTouchEvent', {
    type, touchPoints: xs.map((x, id) => ({x, y: 350, id}))
  });
  await touch('touchStart', 125, 215);
  await touch('touchMove', 80, 260);
  await touch('touchEnd');
  assert(Math.abs(await scale() - 2) < .03);
  await click('#close');
  await click('nav a[href="#frames"]');
  assert.equal(new URL(p.url()).hash, '#frames');
  for (const [idx, route] of Object.values(report.routes).entries()) {
    await p.locator('#routes button').nth(idx).click();
    for (const [i, shot] of route.shots.entries()) {
      if (i) await click('#next');
      await loaded('picture');
      assert.equal(await p.locator('#caption').textContent(), shot.title);
      assert.equal(await p.locator('#picture').evaluate((el, name) =>
        el.naturalWidth === 800 && el.naturalHeight === 450 && el.src.includes('/' + name) &&
        document.querySelector('#source').href === el.src, shot.file), true);
    }
    assert(await p.locator('#next').isDisabled());
    await p.locator('#dial').press('Home');
    assert(await p.locator('#prev').isDisabled());
    await click('#still');
    await loaded('sheet');
    await click('#more');
    const before = await scale();
    await click('#later');
    await loaded('sheet');
    assert.equal(await scale(), before);
    assert((await p.locator('#direct').getAttribute('href')).includes(route.shots[1].file));
    await click('#earlier');
    await click('#close');
  }
  for (const [width, height] of [[320, 568], [844, 390], [1200, 800]]) {
    await p.setViewportSize({width, height});
    assert(await okWidth(), 'overflow at ' + width);
    await click('#open');
    await loaded('sheet');
    await click('#fit');
    const image = await p.locator('#sheet').boundingBox();
    assert(image.width <= width + 1 && image.height < height);
    await click('#close');
  }
  await p.goto('about:blank');
  await p.goto(origin + 'index.html#transform');
  await p.waitForFunction(() => {
    const v = document.querySelector('video');
    return v.currentSrc.endsWith(document.querySelector('#raw').getAttribute('href')) &&
      v.currentSrc.includes('together.mp4') && v.readyState >= 2 && v.paused &&
      Math.abs(v.currentTime - 1.9) < .01 && !v.seeking && !v.loop && v.playbackRate === 1;
  });
  await p.locator('video').evaluate(v => { v.currentTime = v.duration - .2; return v.play(); });
  await p.waitForFunction(() => document.querySelector('video').ended);
  assert.deepEqual(errors, []);
  console.log('OK Chromium mobile emulation, 4 videos, fullscreen, speed x1/x0.5/x0.25, #transform, end, picks, pan/pinch, reels, widths 320/390/844/1200');
}

(async () => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM || '/usr/bin/chromium'});
  try { await test(browser); } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
