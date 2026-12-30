// Opens the real page in a browser, with the relay faked. Run: npm run test:page
import { describe, test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { createRequire } from 'node:module';
import { extname, join } from 'node:path';
import { seal, toBase64url } from '../public/partner/crypto.js';
import { dayNumber, dayString } from '../public/partner/cycle.js';

const { chromium } = createRequire(import.meta.url)('playwright');
const root = new URL('../public', import.meta.url).pathname;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' };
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

const DAYS = { 1: 'first day', 3: 'menstrual', 5: 'end of bleed', 6: 'into follicular', 8: 'early follicular', 11: 'late follicular',
  13: 'into ovulation', 14: 'ovulation', 16: 'into luteal', 18: 'early luteal', 21: 'mid luteal', 25: 'late luteal', 28: 'before bleeding' };

describe('the partner page', { concurrency: 4 }, () => {

test('the moon never sits behind the words, even under a phone\'s clock', async () => {
  for (const width of [320, 393]) for (const n of Object.keys(DAYS).map(Number)) {
    const t = await openPage(record({ start: onDay(n) }), { width });
    await t.ready();
    // stand in for the space an iPhone keeps for the clock
    await t.page.evaluate(() => { document.querySelector('header').style.paddingTop = '123px'; dispatchEvent(new Event('hashchange')); });
    await t.page.setViewportSize({ width: width + 1, height: 844 });
    await t.page.clock.runFor(400);
    const gap = () => t.page.evaluate(() => {
      const end = document.getElementById('under').getBoundingClientRect().bottom - document.getElementById('page').getBoundingClientRect().top;
      return Number(document.getElementById('painting').dataset.moonTop) - end;
    });
    for (let i = 0; i < 20 && await gap() < 12; i++) { await t.page.clock.runFor(200); await new Promise(r => setTimeout(r, 50)); }
    assert.ok(await gap() >= 12, `day ${n} at ${width}: ${await gap()}`);
    if (shots && width === 393 && [1, 11, 14, 25].includes(n)) await t.page.screenshot({ path: `${shots}/moon${n}.png` });
    await t.context.close();
  }
});

for (const [dark, width] of [[false, 390], [true, 390], [false, 360], [true, 320]]) {
  test(`every moment fits, ${dark ? 'dark' : 'light'} at ${width}`, async () => {
    for (const n of Object.keys(DAYS).map(Number)) {
      const t = await openPage(record({ start: onDay(n) }), { dark, width });
      await t.ready();
      assert.equal(await t.page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, `day ${n} at ${width}`);
      assert.equal(await t.text('eyebrow'), `june · ${DAYS[n]} · day ${n}`);
      assert.equal(await t.page.locator('.do').count(), 3);
      assert.ok(await t.text('move') && await t.text('coming') && await t.text('headline'));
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
  assert.equal(await t.text('eyebrow'), 'june · mid luteal · day 22');
  await t.context.close();
});

test('coming back picks up what changed, and that sharing stopped', async () => {
  const t = await openPage(record());
  await t.ready();
  const back = () => t.page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
  t.state.rec = record({ start: NOW });
  await back();
  await t.page.getByText('june · first day · day 1').waitFor();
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
    [{ hash: '' }, 'this link looks incomplete. ask for it to be sent again.', false],
    [{ hash: '#abc.def' }, 'this link looks incomplete. ask for it to be sent again.', false],
    [{ answer: 404 }, 'this page isn’t being shared right now.', false],
    [{ answer: 'offline' }, 'can’t reach tidaily. check your connection and try again.', true],
    [{ answer: 500 }, 'can’t reach tidaily. check your connection and try again.', true],
    [{ hash: `#${random(16)}.${random(32)}` }, 'this link can’t open the page. ask for it to be sent again.', false],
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

test('a late period: her own timing, and nothing that guesses', async () => {
  for (const day of [30, 33, 39, 60]) {
    const t = await openPage(record({ start: onDay(day), pronouns: 'they' }), { width: 320 });
    await t.ready();
    assert.equal(await t.text('headline'), 'their own timing');
    assert.equal(await t.text('eyebrow'), 'june');
    assert.equal(await t.page.locator('#doing-part').isVisible(), false);
    await t.page.locator('#other').click();
    await t.page.getByText('three ways to show up').waitFor();
    const words = await t.page.evaluate(() => document.body.innerText);
    assert.doesNotMatch(words, /\bday \d|days away|\bher\b|\bshe\b|luteal|follicular/);
    assert.equal(await t.page.locator('.more').count(), 0);
    assert.deepEqual(t.problems, []);
    await t.context.close();
  }
});

test('the page uses the pronouns that were picked', async () => {
  for (const [pronouns, title, tells] of [[undefined, 'how she may be doing', 'what she tells you'], ['he', 'how he may be doing', 'what he tells you'],
    ['they', 'how they may be doing', 'what they tell you'], ['toString', 'how she may be doing', 'what she tells you']]) {
    const t = await openPage(record({ pronouns, start: onDay(21) }));
    await t.ready();
    assert.equal(await t.text('doing-title'), title);
    assert.ok((await t.text('footer-tells')).startsWith(tells));
    if (['he', 'they'].includes(pronouns)) {
      await t.page.locator('#other').click();
      await t.page.locator('.more').click();
      assert.doesNotMatch(await t.page.locator('body').textContent(), /\b(she|her|hers|herself|wom[ae]n)\b/);
    }
    await t.context.close();
  }
});

test('a stock the house nudge opens the list', async () => {
  const t = await openPage(record({ start: onDay(21) }));
  await t.ready();
  await t.page.locator('#coming-list').click();
  await t.page.locator('#groceries').waitFor({ state: 'visible' });
  await t.context.close();
});

test('her playbook, on the card, in what not to say and on the list', async () => {
  const long = 'mac'.repeat(33), playbook = { upset: '<b>a hug</b>', dont: "you're just tired", food: long };
  const t = await openPage(record({ playbook, feelings: ['low'], feltOn: NOW }), { width: 320 });
  await t.ready();
  assert.equal(await t.text('felt-note'), 'june says: “when i’m upset, first: <b>a hug</b>”');
  assert.equal(await t.page.locator('.felt:visible').count(), 1);
  await t.page.locator('#other').click();
  await t.page.locator('#closer .slab', { hasText: 'june says, please don’t say' }).getByText('“you’re just tired”').waitFor();
  if (shots) { await t.page.getByText('say this, not that').scrollIntoViewIfNeeded(); await t.page.screenshot({ path: `${shots}/playbook-say.png` }); }
  await t.page.locator('#food-list').click();
  await t.page.locator('#comfort').waitFor({ state: 'visible' });
  assert.equal(await t.text('comfort-words'), `“${long}”`);
  assert.equal(await t.page.evaluate(() => { const d = document.querySelector('#groceries .sheet'); return d.scrollWidth <= d.clientWidth; }), true);
  if (shots) { await t.page.waitForTimeout(500); await t.page.screenshot({ path: `${shots}/playbook-list.png` }); }
  assert.deepEqual(t.problems, []);
  t.state.rec = record();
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
  const one = t.page.locator('.do'), detail = t.page.locator('#detail');
  assert.ok(!(await t.page.locator('body').textContent()).includes('[object'));
  for (const [i, title] of ['energy', 'attention', 'hormones'].entries()) {
    assert.ok((await one.nth(i).locator('.detail').textContent()).length > 5);
    await one.nth(i).click();
    assert.equal(await t.text('detail-title'), title === 'attention' ? 'where her attention is' : title);
    if (title === 'attention') assert.doesNotMatch(await detail.textContent(), /undefined|halo|inward|outward|balanced/);
    if (title === 'hormones') assert.equal(await detail.locator('.role[aria-pressed="true"]').count(), 0);
    else assert.ok(await detail.locator('.value, .now').textContent());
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
    assert.equal(await t.page.locator('#closer .slab').count(), 4);
    assert.equal(await t.page.evaluate(() => document.activeElement.classList.contains('close')), false);
    assert.equal(await t.page.evaluate(() => { const d = document.querySelector('#closer .sheet'); return d.scrollWidth <= d.clientWidth; }), true);
    assert.equal(await t.page.locator('#closer .science').isVisible(), false);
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

test('the page behind a pop-up holds still, and is where it was after', async () => {
  const t = await openPage(record());
  await t.ready();
  const top = () => t.page.locator('#move').evaluate(el => Math.round(el.getBoundingClientRect().top));
  const tall = () => t.page.evaluate(() => document.documentElement.scrollHeight), full = await tall();
  const openers = [['detail', t.page.locator('#doing button').first()], ['closer', t.page.locator('#other')]];
  for (const [id, opener] of openers) {
    await opener.evaluate(el => el.scrollIntoView({ block: 'center' }));
    const was = await top();
    await opener.click();
    await t.page.locator(`#${id}`).waitFor({ state: 'visible' });
    const opened = await top();
    // iPhones leave a bare strip at the bottom of a home screen app if the page gets short
    assert.equal(await tall(), full, `${id} left the page short`);
    // to the end of the pop-up and well past it, then back up past its start
    for (const y of [700, 40]) {   // on the pop-up, then above it
      await t.page.mouse.move(195, y);
      for (const by of [4000, 900, -9000, -900]) {
        await t.page.mouse.wheel(0, by);
        await t.page.waitForTimeout(120);
        assert.equal(await top(), opened, `${id} at ${y}, ${by}`);
      }
    }
    await t.page.locator(`#${id} .close`).first().click();
    await t.page.locator(`#${id}`).waitFor({ state: 'hidden' });
    assert.ok(Math.abs(await top() - was) <= 1, `${id} moved the page from ${was} to ${await top()}`);
    assert.equal(await tall(), full);
    await t.page.mouse.wheel(0, 200);
    await t.page.waitForTimeout(150);
    assert.notEqual(await top(), was, 'and it scrolls again');
  }
  await t.context.close();
});

test('any day of the cycle is a touch away', async () => {
  for (const [width, dark, start] of [[320, false, onDay(21)], [390, true, onDay(29)]]) {
    const t = await openPage(record({ start }), { width, dark });
    await t.ready();
    const n = start === onDay(21) ? 21 : 29, closer = t.page.locator('#closer');
    await t.page.locator('#hero').click();
    await closer.waitFor();
    assert.equal(await t.text('closer-eyebrow'), n === 21 ? 'mid luteal · day 21 of 28' : 'before bleeding · day 29');
    await closer.locator('.more').click();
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
    // and it all folds away again, with the button still in reach
    await detail.locator('.close').click();
    const more = closer.locator('.more');
    assert.equal(await more.textContent(), 'show less');
    await more.click();
    assert.equal(await more.textContent(), 'tell me more');
    assert.equal(await closer.locator('.science').isVisible(), false);
    assert.ok(await more.evaluate(el => { const r = el.getBoundingClientRect(); return r.top >= 0 && r.bottom <= innerHeight; }));
    assert.deepEqual(t.problems, []);
    await t.context.close();
  }
});

test('another idea swaps the move, stays for today, and nobody hears about it', async () => {
  for (const motion of ['reduce', 'no-preference']) {
    const t = await openPage(record(), { motion, width: 320 }), another = t.page.locator('#another');
    await t.ready();
    const first = await t.text('move'), before = t.sent.length, seen = [first];
    await another.scrollIntoViewIfNeeded();
    await t.page.evaluate(() => scrollBy(0, 120));
    const top = () => another.evaluate(el => el.getBoundingClientRect().top), spot = await top();
    for (let i = 0; i < 4; i++) {
      await another.click();
      seen.push(await t.text('move'));
      await t.page.waitForTimeout(60);
      const now = await top();
      assert.ok(Math.abs(now - spot) <= 3, `the button stays put: ${spot} to ${now}, ${seen.at(-1)}, at ${await t.page.evaluate(() => scrollY)}`);
    }
    assert.equal(new Set(seen).size, 5);
    assert.equal(t.sent.length, before);
    if (shots) { await t.page.waitForTimeout(500); await t.page.screenshot({ path: `${shots}/another.png`, fullPage: true }); }
    await t.page.reload();
    await t.ready();
    assert.equal(await t.text('move'), seen.at(-1));
    await another.click();                 // and around again
    assert.equal(await t.text('move'), first);
    await another.click();
    await t.page.clock.setSystemTime(new Date('2026-12-22T09:00:00'));
    await t.page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
    await t.page.getByText('june · mid luteal · day 22').waitFor();
    assert.equal(await t.text('move'), seen.at(-1));   // tomorrow's own, the last one he was shown
    await t.page.locator('#other').click();
    await t.page.locator('#closer').waitFor();
    await t.page.locator('#closer .back').click();
    await t.page.locator('#closer').waitFor({ state: 'hidden' });
    assert.deepEqual(t.problems, []);
    await t.context.close();
  }
  const asked = await openPage(record({ ask: 'space', askedOn: NOW }));
  await asked.ready();
  assert.equal(await asked.text('move'), 'give her the evening');
  assert.equal(await asked.page.locator('#another').isVisible(), false);
  await asked.context.close();
});

test('what she asks for comes first', async () => {
  const t = await openPage(record({ ask: 'hold', askedOn: NOW, feelings: ['tired'], feltOn: NOW }), { width: 320 });
  await t.ready();
  assert.equal(await t.page.locator('.felt:visible').count(), 1);   // one card, whatever she sent
  assert.equal(await t.text('felt-words'), 'tired');
  assert.equal(await t.text('felt-note'), 'what would help: “hold me”');
  assert.equal(await t.text('move'), 'sit close and stay a while');
  assert.equal(await t.page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true);
  if (shots) await t.page.screenshot({ path: `${shots}/asked.png`, fullPage: true });
  await t.context.close();
});

test('an ask can come on its own', async () => {
  const t = await openPage(record({ ask: 'load', askedOn: NOW }));
  await t.ready();
  assert.equal(await t.text('felt-who'), 'from june, today');
  assert.equal(await t.text('felt-words'), '“take something off my plate”');
  assert.equal(await t.page.locator('#felt-note').isVisible(), false);
  assert.equal(await t.text('move'), 'handle dinner tonight, start to finish');
  await t.context.close();
});

async function openGroceries(t) {
  await t.page.locator('#other').click();
  await t.page.locator('.slab', { hasText: 'feed her well' }).locator('#food-list').click();
  await t.page.locator('#groceries').waitFor({ state: 'visible' });
}

test('added to a home screen, it opens the last link that worked', async () => {
  const t = await openPage(record());
  await t.ready();
  await t.page.goto('about:blank');
  await t.page.goto(base);   // how an installed app starts: no private part
  await t.ready();
  assert.match(await t.text('eyebrow'), /^june/);
  // a broken link says so, and doesn't replace the good one
  await t.page.goto(`${base}#abc.def`);
  await t.page.locator('#message').waitFor({ state: 'visible' });
  await t.page.goto('about:blank');
  await t.page.goto(base);
  await t.ready();
  assert.deepEqual(t.problems, []);
  for (const s of t.sent) assert.ok(!s.includes(t.link.key));
  await t.context.close();
});

test('android can install it, and iphones are left alone', async () => {
  const folder = await mkdtemp(join(tmpdir(), 'tidaily-'));
  const context = await chromium.launchPersistentContext(folder);   // private windows can't install
  const page = await context.newPage();
  await page.goto(base);
  await page.locator('link[rel=manifest]').waitFor({ state: 'attached' });
  const cdp = await context.newCDPSession(page);
  const { errors, data } = await cdp.send('Page.getAppManifest');
  assert.deepEqual(errors, []);
  assert.equal(JSON.parse(data).start_url, '/partner/');
  assert.deepEqual((await cdp.send('Page.getInstallabilityErrors')).installabilityErrors, []);
  await context.close();
  await rm(folder, { recursive: true });

  const phone = await browser.newContext({ userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' });
  const safari = await phone.newPage();
  await safari.goto(base);
  await safari.locator('#message-text', { hasText: 'incomplete' }).waitFor();
  assert.equal(await safari.locator('link[rel=manifest]').count(), 0);
  await phone.close();
});

test('grocery ticks stay, clear, and run out after three days', async () => {
  const t = await openPage(record());
  await t.ready();
  await openGroceries(t);
  const first = t.page.locator('.item').first(), pressed = () => first.getAttribute('aria-pressed');
  assert.equal(await t.page.locator('#clear').isVisible(), false);
  // close at the top goes back to the page it was opened from
  await t.page.locator('#groceries .close').first().click({ timeout: 3000 });
  assert.equal(await t.page.locator('#closer').isVisible(), true);
  await t.page.locator('#food-list').click();
  await first.click();
  assert.equal(await pressed(), 'true');
  if (shots) await t.page.screenshot({ path: `${shots}/groceries.png` });
  await t.page.reload();
  await t.ready();
  await openGroceries(t);
  assert.equal(await pressed(), 'true');
  await t.page.locator('#clear').click();
  assert.equal(await pressed(), 'false');
  await first.click();
  await t.page.clock.setSystemTime(new Date('2026-12-24T11:00:00'));
  await t.page.reload();
  await t.ready();
  await openGroceries(t);
  assert.equal(await t.page.locator('.item[aria-pressed="true"]').count(), 0);
  await t.context.close();
});

});
