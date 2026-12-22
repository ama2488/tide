// Opens the real page in a browser, with the relay faked. Run: npm run test:page
import { describe, test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { extname } from 'node:path';
import { seal, toBase64url } from '../public/partner/crypto.js';
import { dayNumber, dayString } from '../public/partner/cycle.js';

const { chromium } = createRequire(import.meta.url)('playwright');
const root = new URL('../public', import.meta.url).pathname;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.woff2': 'font/woff2' };
const csp = (await readFile(new URL('../../netlify.toml', import.meta.url), 'utf8')).match(/Content-Security-Policy = "([^"]+)"/)[1];
const NOW = '2026-12-21', shots = process.env.SHOTS;
let server, browser, base;

before(async () => {
  server = createServer(async (req, res) => {
    const path = req.url.split('?')[0].replace(/\/$/, '/index.html');
    try {
      const body = await readFile(root + path);
      res.writeHead(200, { 'Content-Type': types[extname(path)] || 'text/plain', 'Content-Security-Policy': csp }).end(body);
    } catch { res.writeHead(404).end(); }
  }).listen(0);
  base = `http://localhost:${server.address().port}/partner/`;
  browser = await chromium.launch();
});
after(async () => { await browser.close(); server.close(); });

const random = n => toBase64url(crypto.getRandomValues(new Uint8Array(n)));
const onDay = n => dayString(dayNumber(NOW) - n + 1);   // a start that makes NOW cycle day n
const record = (over = {}) => ({ v: 1, name: 'june', start: onDay(21), cycle: 28, period: 5, grace: 10,
  feelings: [], feltOn: null, updated: '2026-12-21T09:00:00Z', ...over });

async function openPage(rec, { width = 390, dark = false, motion = 'reduce', answer, hash, scale = 1 } = {}) {
  const link = { id: random(16), key: random(32) };
  const context = await browser.newContext({ viewport: { width, height: 844 }, deviceScaleFactor: scale,
    colorScheme: dark ? 'dark' : 'light', reducedMotion: motion });
  const page = await context.newPage(), problems = [], sent = [];
  await page.clock.install({ time: new Date(`${NOW}T10:00:00`) });
  page.on('console', m => { if (['error', 'warning'].includes(m.type())) problems.push(m.text()); });
  page.on('pageerror', e => problems.push(String(e)));
  page.on('request', r => sent.push(r.url() + (r.postData() || '') + JSON.stringify(r.headers())));
  const state = { rec, answer };
  await page.route('**/api/partner', async r => {
    if (state.answer === 'offline') return r.abort();
    if (state.answer) return r.fulfill({ status: state.answer });
    return r.fulfill({ json: { blob: await seal(state.rec, link), at: NOW } });
  });
  await page.goto(base + (hash ?? `#${link.id}.${link.key}`));
  return { page, context, problems, sent, link, state,
    text: id => page.locator(`#${id}`).textContent(), ready: () => page.locator('#page').waitFor({ state: 'visible' }) };
}

describe('the partner page', { concurrency: 4 }, () => {

for (const [dark, width] of [[false, 390], [true, 390], [false, 360], [true, 320]]) {
  test(`every moment fits, ${dark ? 'dark' : 'light'} at ${width}`, async () => {
    for (const n of [1, 3, 5, 6, 8, 11, 13, 14, 16, 18, 21, 25, 28]) {
      const t = await openPage(record({ start: onDay(n) }), { dark, width });
      await t.ready();
      assert.equal(await t.page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, `day ${n} at ${width}`);
      assert.equal(await t.text('eyebrow'), `june · day ${n} of 28`);
      assert.equal(await t.page.locator('.row').count(), 4);
      if (shots && width === 390 && [3, 11, 14, 21, 28].includes(n)) await t.page.screenshot({ path: `${shots}/day${n}${dark ? '-dark' : ''}.png`, fullPage: true });
      assert.deepEqual(t.problems, [], `day ${n}`);
      await t.context.close();
    }
  });
}

test('a check-in shows today and is gone tomorrow, without a reload', async () => {
  const t = await openPage(record({ feelings: ['tired', 'irritable'], feltOn: NOW }));
  await t.ready();
  assert.equal(await t.text('felt-who'), 'june checked in today');
  assert.equal(await t.text('felt-words'), 'tired and irritable');
  await t.page.clock.setSystemTime(new Date('2026-12-22T00:01:00'));
  await t.page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
  await t.page.locator('#felt').waitFor({ state: 'hidden' });
  assert.equal(await t.text('eyebrow'), 'june · day 22 of 28');
  await t.context.close();
});

test('coming back picks up what changed, and that sharing stopped', async () => {
  const t = await openPage(record());
  await t.ready();
  const back = () => t.page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
  t.state.rec = record({ start: NOW });
  await back();
  await t.page.getByText('june · day 1 of 28').waitFor();
  t.state.answer = 'offline';
  await back();
  await t.page.waitForTimeout(200);
  assert.equal(await t.page.locator('#page').isVisible(), true);
  t.state.answer = 404;
  await back();
  await t.page.getByText('this page isn’t being shared right now.').waitFor();
  assert.equal(await t.page.locator('#page').isVisible(), false);
  await t.context.close();
});

test('a name is only ever text', async () => {
  const name = '<img src=x onerror=alert(1)>👩‍❤️‍👩';
  const t = await openPage(record({ name, feelings: ['low'], feltOn: NOW }), { width: 320 });
  await t.ready();
  assert.equal(await t.text('felt-who'), `${name} checked in today`);
  assert.equal(await t.page.locator('img').count(), 0);
  assert.equal(await t.page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true);
  assert.deepEqual(t.problems, []);
  await t.context.close();
});

test('calm words when it can’t open', async () => {
  for (const [options, words, retry] of [
    [{ hash: '' }, 'this link looks incomplete. ask them to send it again.', false],
    [{ hash: '#abc.def' }, 'this link looks incomplete. ask them to send it again.', false],
    [{ answer: 404 }, 'this page isn’t being shared right now.', false],
    [{ answer: 'offline' }, 'can’t reach tidaily. check your connection and try again.', true],
    [{ answer: 500 }, 'can’t reach tidaily. check your connection and try again.', true],
    [{ hash: `#${random(16)}.${random(32)}` }, 'this link can’t open the page. ask them to send it again.', false],
  ]) {
    const t = await openPage(record(), options);
    await t.page.getByText(words).waitFor();
    assert.equal(await t.page.locator('#retry').isVisible(), retry, words);
    if (options.answer === 'offline') {
      t.state.answer = null;
      await t.page.locator('#retry').click();
      await t.ready();
    }
    await t.context.close();
  }
});

test('says when it may be out of date', async () => {
  const t = await openPage(record({ start: onDay(39) }));
  await t.ready();
  assert.equal(await t.page.locator('#stale').isVisible(), true);
  await t.context.close();
});

test('the key never leaves the page', async () => {
  const t = await openPage(record());
  await t.ready();
  assert.ok(t.sent.length > 5);
  for (const s of t.sent) assert.ok(!s.includes(t.link.key), s.slice(0, 80));
  assert.ok(!t.sent.filter(s => !s.includes('"op"')).some(s => s.includes(t.link.id)));
  await t.context.close();
});

test('today’s three readings, painted like the app, each open', async () => {
  const t = await openPage(record({ start: onDay(10) }));
  await t.ready();
  const one = t.page.locator('.one'), detail = t.page.locator('#detail');
  assert.deepEqual(await one.locator('.label').allTextContents(), ['energy', 'attention', 'hormones']);
  assert.ok(!(await t.page.locator('body').textContent()).includes('[object'));
  for (const [i, title] of ['energy', 'attention', 'hormones'].entries()) {
    const label = await one.nth(i).locator('.reading').textContent();
    assert.ok(label);
    await one.nth(i).click();
    assert.equal(await t.text('detail-title'), title);
    if (title === 'hormones') assert.equal(await detail.locator('.role[aria-pressed="true"]').count(), 0);
    else assert.equal(await detail.locator('.value, .now').textContent(), label);
    await detail.locator('.close').click();
  }
  assert.deepEqual(t.problems, []);
  await t.context.close();
});

test('the hero flies, then opens everything for the moment', async () => {
  for (const motion of ['reduce', 'no-preference']) {
    const t = await openPage(record(), { motion });
    await t.ready();
    await t.page.locator('#hero').scrollIntoViewIfNeeded();
    await t.page.locator('#hero').click();
    await t.page.locator('#closer').waitFor({ state: 'visible', timeout: 6000 });
    assert.equal(await t.page.locator('#closer .entry').count(), 32);
    assert.equal(await t.page.evaluate(() => document.activeElement.classList.contains('close')), false);
    assert.equal(await t.page.evaluate(() => { const d = document.querySelector('#closer .sheet'); return d.scrollWidth <= d.clientWidth; }), true);
    if (shots && motion === 'reduce') await t.page.screenshot({ path: `${shots}/closer.png` });
    await t.page.locator('#closer .close').first().click();
    await t.page.locator('#closer').waitFor({ state: 'hidden' });
    await t.page.waitForTimeout(1700);
    await t.page.locator('#hero').click();
    await t.page.locator('#closer').waitFor({ state: 'visible', timeout: 6000 });
    assert.deepEqual(t.problems, []);
    await t.context.close();
  }
});

test('any day of the cycle is a touch away', async () => {
  for (const [width, dark, start] of [[320, false, onDay(21)], [390, true, onDay(33)]]) {
    const t = await openPage(record({ start }), { width, dark });
    await t.ready();
    const n = start === onDay(21) ? 21 : 33, closer = t.page.locator('#closer');
    await t.page.locator('#hero').click();
    await closer.waitFor();
    assert.equal(await t.text('closer-eyebrow'), n === 21 ? 'day 21 of 28 · inner autumn' : 'day 33 · inner autumn');
    assert.equal(await closer.locator('.plot').count(), 0);   // curves only open on a tap

    // tap a hormone for its curve, slide along it, and everything follows
    const detail = t.page.locator('#detail');
    await closer.locator('.hormone', { hasText: 'progesterone' }).click();
    await detail.waitFor();
    assert.equal(await detail.locator('.role[aria-pressed="true"] b').textContent(), 'progesterone');
    assert.equal(await detail.locator('.sheet').evaluate(d => d.scrollWidth <= d.clientWidth), true);
    if (shots) { await t.page.waitForTimeout(500); await t.page.screenshot({ path: `${shots}/detail${width}.png` }); }
    const plot = detail.locator('.plot');
    await t.page.waitForTimeout(400);
    const box = await plot.boundingBox(), x = d => box.x + ((d - .5) / 28 * 326 + 4) / 334 * box.width;
    await t.page.mouse.move(x(3), box.y + 60);
    await t.page.mouse.down();
    await t.page.mouse.move(x(9), box.y + 60);
    await t.page.mouse.move(x(14), box.y + 60);
    await t.page.mouse.up();
    assert.equal(await detail.locator('.when .label').textContent(), 'day 14 · ovulation');
    await plot.press('ArrowLeft');
    assert.equal(await plot.getAttribute('aria-valuetext'), 'day 13, into ovulation');
    await detail.locator('.close').click();

    // and any signal's own curve, the app's nine
    assert.equal(await closer.locator('.signal').count(), 9);
    assert.equal(await closer.locator('.signal', { hasText: 'libido' }).count(), 1);
    await closer.locator('.signal', { hasText: 'sleep' }).click();
    assert.equal(await t.text('detail-title'), 'sleep');
    assert.equal(await detail.locator('.now').textContent(), n === 21 ? 'steady' : 'lighter');
    await detail.locator('.close').click();
    await detail.waitFor({ state: 'hidden' });

    // today's sky stays put at the top of the page, and melts into bare paper
    const [scrolled, tall, wide, far] = await closer.evaluate(async d => {
      const look = getComputedStyle(d), [w, h] = look.backgroundSize.split(' ').map(parseFloat);
      const img = new Image();
      img.src = look.backgroundImage.match(/url\("(blob:.+?)"\)/)[1];
      await img.decode();
      const c = document.createElement('canvas');
      [c.width, c.height] = [img.width, img.height];
      c.getContext('2d').drawImage(img, 0, 0);
      const all = c.getContext('2d').getImageData(0, 0, c.width, c.height).data, average = y => {
        const p = all.subarray(y * c.width * 4, (y + 60) * c.width * 4), sum = [0, 0, 0];
        for (let i = 0; i < p.length; i++) if (i % 4 < 3) sum[i % 4] += p[i] / (p.length / 4);
        return sum;
      };
      const top = average(40), bottom = average(c.height - 60);
      return [d.querySelector('.sheet').scrollTop, h - d.clientHeight, w - d.clientWidth, Math.hypot(...top.map((v, i) => v - bottom[i]))];
    });
    assert.ok(scrolled > 0 && tall >= 0 && wide === 0 && far > 12, JSON.stringify([scrolled, tall, wide, far]));

    if (n === 21) {   // a short list shows in full, with nothing more to open
      const count = () => closer.locator('.entry:visible').count(), before = await count(), more = closer.locator('.rest').first();
      await more.click();
      assert.ok(await count() > before);
      assert.equal(await more.textContent(), 'show less');
      await more.click();
      assert.equal(await count(), before);
      assert.ok(await more.evaluate(el => { const r = el.getBoundingClientRect(); return r.top >= 0 && r.bottom <= innerHeight; }));
    }

    // the wheel, any phase, then home
    await closer.getByText('the cycle at a glance').click();
    // the words are really there to see, from the top, over the painting
    assert.deepEqual(await detail.evaluate(d => {
      const s = d.querySelector('.sheet'), b = d.querySelector('.wheel svg').getBoundingClientRect();
      return [s.scrollTop, d.scrollTop, b.top > d.getBoundingClientRect().top, document.elementFromPoint(b.x + b.width / 2, b.y + 60).closest('.wheel') !== null];
    }), [0, 0, true, true]);
    assert.equal(await detail.locator('.wheel .big').textContent(), String(n));
    await detail.locator('.phase', { hasText: 'follicular' }).click();
    assert.equal(await detail.locator('.wheel .big').textContent(), '9');
    await detail.getByText('back to today').click();
    assert.ok((await detail.locator('.when .label').textContent()).startsWith(`today · day ${n}`));
    await detail.locator('.phase', { hasText: 'follicular' }).click();
    // looking at another app and coming back keeps the place
    const again = t.page.waitForResponse('**/api/partner');
    await t.page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
    await again;
    await t.page.waitForTimeout(200);
    assert.equal(await detail.locator('.wheel .big').textContent(), '9');
    assert.equal(await closer.locator('.sheet').evaluate(d => d.scrollWidth <= d.clientWidth), true);
    assert.deepEqual(t.problems, []);
    await t.context.close();
  }
});

test('grocery ticks stay, clear, and run out after three days', async () => {
  const t = await openPage(record());
  await t.ready();
  await t.page.locator('#groceries-link').click();
  const first = t.page.locator('.item').first(), pressed = () => first.getAttribute('aria-pressed');
  assert.equal(await t.page.locator('#clear').isVisible(), false);
  await first.click();
  assert.equal(await pressed(), 'true');
  if (shots) await t.page.screenshot({ path: `${shots}/groceries.png` });
  await t.page.reload();
  await t.ready();
  await t.page.locator('#groceries-link').click();
  assert.equal(await pressed(), 'true');
  await t.page.locator('#clear').click();
  assert.equal(await pressed(), 'false');
  await first.click();
  await t.page.clock.setSystemTime(new Date('2026-12-24T11:00:00'));
  await t.page.reload();
  await t.ready();
  await t.page.locator('#groceries-link').click();
  assert.equal(await t.page.locator('.item[aria-pressed="true"]').count(), 0);
  await t.context.close();
});

});
