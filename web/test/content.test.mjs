import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { build, render, outFile } from '../tools/extract.mjs';

const c = build();

test('thirteen moments, every section filled', () => {
  assert.equal(Object.keys(c.moments).length, 13);
  for (const [id, m] of Object.entries(c.moments)) {
    for (const k of ['headline', 'under', 'coming', 'why', 'mood', 'company', 'energyLabel', 'attentionLabel', 'hormoneLabel', 'phase']) assert.ok(m[k], `${id} ${k}`);
    assert.ok(m.moves.length >= 2, id);
    assert.equal(m.doing.length, 3, id);
    assert.ok(m.notice.length >= 3, id);
    assert.deepEqual(m.ways.map(w => w.way), ['lighten her load', 'feed her well', 'be close'], id);
    assert.equal(m.say.length, 3, id);
    for (const i of [...m.moves, ...m.doing, ...m.notice, ...m.ways, ...m.say]) assert.ok(Object.values(i).every(Boolean), `${id} ${JSON.stringify(i)}`);
    assert.equal(m.palette.length, 4, id);
  }
  assert.equal(c.moments.firstDay.energyLabel, 'turning');
  assert.deepEqual(Object.keys(c.asks), ['hold', 'space', 'load', 'listen', 'nothing']);
});

test('six check-in groups, every feeling named, every grocery window filled', () => {
  assert.deepEqual(Object.keys(c.checkIns), ['low', 'anxious', 'tired', 'achy', 'foggy', 'good']);
  for (const g of Object.values(c.checkIns)) assert.ok(g.length >= 3);
  assert.equal(Object.keys(c.feelings).length, 17);
  assert.equal(Object.keys(c.aisles).length, 6);
  for (const g of Object.values(c.groceries)) assert.ok(g.length > 10);
});

test('attention is said plainly, with a phrase for every level', () => {
  const page = readFileSync(new URL('../public/partner/app.js', import.meta.url), 'utf8');
  const known = [...page.match(/const FOCUS = \{([^}]+)\}/)[1].matchAll(/'([^']+)': /g)].map(m => m[1]);
  for (const [id, m] of Object.entries(c.moments)) {
    assert.ok(known.includes(m.attentionLabel), `${id} ${m.attentionLabel}`);
    assert.doesNotMatch([m.attentionWhy, m.mood, m.company].join(' '), /inward|outward/, id);
  }
});

test('no markup left over, no mention of what stays out', () => {
  const text = JSON.stringify(c);
  assert.doesNotMatch(text, /\*\*|\[name\]|fertile|pregnan/i);
});

test('the depth behind each moment is all there, and leaves out what’s private', () => {
  for (const [id, m] of Object.entries(c.moments)) {
    for (const k of ['happening', 'canFeel', 'science', 'inside', 'energyWhy', 'attentionWhy']) assert.ok(m[k], `${id} ${k}`);
    assert.doesNotMatch(JSON.stringify(m), /cervical|twinge/, id);
    assert.equal(Object.keys(m.forecast).length, 9);
  }
  assert.equal(Object.keys(c.signals).length, 10);
  assert.equal(Object.keys(c.hormones).length, 5);
});

test('food notes are about her, not him', () => {
  const notes = Object.values(c.groceries).flat();
  assert.deepEqual(notes.filter(n => /\byou/.test(JSON.stringify(n))), []);
});

test('the committed file is current (run npm run content)', () => {
  assert.equal(readFileSync(outFile, 'utf8'), render());
});

test('nothing iced or frozen is ever suggested', () => {
  for (const [id, m] of Object.entries(c.moments)) {
    assert.doesNotMatch(JSON.stringify([m.moves, m.notice, m.ways, m.coming]), /\biced?\b|frozen|freezer|gelato|smoothie|cocoa/i, id);
  }
});

test('it’s written about her', () => {
  const lines = [...Object.values(c.moments), c.late].map(({ headline, under, moves, ways, say }) => [headline, under, moves, ways, say]);
  assert.doesNotMatch(JSON.stringify([lines, c.checkIns, c.asks]), /\b(them|their|themselves)\b/i);
});

test('every day has one food card, which holds the way to the list', () => {
  for (const m of [...Object.values(c.moments), c.late]) assert.equal(m.ways.filter(w => w.way.startsWith('feed ')).length, 1);
});

test('some phases have a nudge to stock the house, with the list a tap away', () => {
  const nudged = Object.values(c.moments).filter(m => m.moves.some(i => i.list)).map(m => m.name);
  assert.deepEqual(nudged, ['menstrual', 'into follicular', 'early luteal', 'mid luteal', 'late luteal']);
  assert.equal(c.moments.midLuteal.comingList, true);
  assert.doesNotMatch(JSON.stringify(c), /\[(list|food)\]/);
});

test('every moment has its paint', async () => {
  const { PAINT } = await import('../public/partner/palette.js');
  assert.deepEqual(Object.keys(PAINT).sort(), Object.keys(c.moments).sort());
  for (const colors of Object.values(PAINT)) assert.equal(colors.length, 4);
});
