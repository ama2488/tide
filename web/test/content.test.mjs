import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { build, render, outFile } from '../tools/extract.mjs';

const c = build();

test('thirteen moments, every section filled', () => {
  assert.equal(Object.keys(c.moments).length, 13);
  for (const [id, m] of Object.entries(c.moments)) {
    for (const k of ['happening', 'canFeel', 'mood', 'company', 'energyLabel', 'attentionLabel', 'hormoneLabel', 'phase']) assert.ok(m[k], `${id} ${k}`);
    for (const k of ['lines', 'beThere', 'plan', 'goodToKnow']) assert.ok(m[k].length >= 3, `${id} ${k}`);
    for (const k of ['beThere', 'plan', 'goodToKnow']) for (const i of m[k]) assert.ok(i.title && i.text, `${id} ${k} ${i.title}`);
    assert.equal(m.dinners.length, 4, id);
    assert.equal(m.palette.length, 4, id);
  }
  assert.equal(c.moments.firstDay.energyLabel, 'turning');
});

test('six check-in groups, every feeling named, every grocery window filled', () => {
  assert.deepEqual(Object.keys(c.checkIns), ['low', 'anxious', 'tired', 'achy', 'foggy', 'good']);
  for (const g of Object.values(c.checkIns)) assert.ok(g.length >= 3);
  assert.equal(Object.keys(c.feelings).length, 17);
  assert.equal(Object.keys(c.aisles).length, 6);
  for (const g of Object.values(c.groceries)) assert.ok(g.length > 10);
});

test('no markup left over, no mention of what stays out', () => {
  const text = JSON.stringify(c);
  assert.doesNotMatch(text, /\*\*|\[name\]|fertile|pregnan/i);
});

test('the depth behind each moment is all there, and leaves out what’s private', () => {
  for (const [id, m] of Object.entries(c.moments)) {
    for (const k of ['science', 'inside', 'energyWhy', 'attentionWhy', 'whyBeThere', 'whyCook', 'whyPlan']) assert.ok(m[k], `${id} ${k}`);
    for (const k of ['expect', 'bestFor', 'nutrients']) assert.ok(m[k].length >= 2, `${id} ${k}`);
    assert.doesNotMatch(JSON.stringify([m.expect, m.bestFor, m.nutrients]), /\byou|cervical|twinge/, id);
    assert.doesNotMatch(JSON.stringify(m), /cervical|twinge/, id);
    assert.equal(Object.keys(m.forecast).length, 9);
  }
  assert.equal(Object.keys(c.signals).length, 10);
  assert.equal(Object.keys(c.hormones).length, 5);
});

test('food notes are about them, not the partner', () => {
  const notes = [...Object.values(c.moments).flatMap(m => m.dinners), ...Object.values(c.groceries).flat()];
  assert.deepEqual(notes.filter(n => /\byou/.test(JSON.stringify(n))), []);
});

test('the committed file is current (run npm run content)', () => {
  assert.equal(readFileSync(outFile, 'utf8'), render());
});

test('nothing iced or frozen is ever suggested to a partner', () => {
  for (const [id, m] of Object.entries(c.moments)) {
    for (const i of [...m.beThere, ...m.plan, ...m.dinners]) assert.doesNotMatch(`${i.title} ${i.text}`, /\biced?\b|frozen|gelato|smoothie|cocoa/i, id);
  }
});

test('every moment has its paint', async () => {
  const { PAINT } = await import('../public/partner/palette.js');
  assert.deepEqual(Object.keys(PAINT).sort(), Object.keys(c.moments).sort());
  for (const colors of Object.values(PAINT)) assert.equal(colors.length, 4);
});
