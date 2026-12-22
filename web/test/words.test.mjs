import test from 'node:test';
import assert from 'node:assert/strict';
import { build } from '../tools/extract.mjs';
import { pageFor } from '../public/partner/words.js';
import { weekList } from '../public/partner/groceries.js';
import { makeCycle, dayNumber, dayString } from '../public/partner/cycle.js';

const content = build();
const record = (over = {}) => ({ v: 1, name: 'june', start: '2026-12-01', cycle: 28, period: 5, grace: 10,
  feelings: [], feltOn: null, updated: '2026-12-01T09:00:00Z', ...over });
const plus = (day, n) => dayString(dayNumber(day) + n);
const note = feelings => pageFor(record({ feelings, feltOn: '2026-12-21' }), '2026-12-21', content).checkIn;

test('the day at the top', () => {
  const p = pageFor(record(), '2026-12-21', content);
  assert.equal(p.eyebrow, 'june · day 21 of 28');
  assert.equal(p.momentName, 'mid luteal');
  assert.equal(p.periodLine, 'period in ~8 days');
  assert.equal(p.checkIn, null);
});

test('a check-in shows only on its own day', () => {
  const r = record({ feelings: ['tired', 'irritable'], feltOn: '2026-12-21' });
  assert.equal(pageFor(r, '2026-12-21', content).checkIn.words, 'tired and irritable');
  assert.equal(pageFor(r, '2026-12-22', content).checkIn, null);
  assert.equal(pageFor(r, '2026-12-20', content).checkIn, null);
});

test('the note follows the first feeling on the list', () => {
  assert.ok(content.checkIns.low.includes(note(['foggy', 'low']).note));
  assert.ok(content.checkIns.tired.includes(note(['good', 'tired']).note));
  assert.ok(content.checkIns.anxious.includes(note(['tired', 'irritable']).note));
  assert.ok(content.checkIns.achy.includes(note(['foggy', 'cramps']).note));
  assert.ok(content.checkIns.foggy.includes(note(['foggy', 'calm']).note));
  assert.equal(note(['cramps', 'low', 'calm']).words, 'cramps, low and calm');
  assert.equal(note(['somethingNew']), null);
  assert.equal(note([]), null);
});

test('no line comes back before its list has run out', () => {
  const seen = {};
  for (let i = 0; i < 28 * 12; i++) {
    const p = pageFor(record({ start: plus('2026-12-01', Math.floor(i / 28) * 28) }), plus('2026-12-01', i), content);
    for (const [k, list] of [['line', 'lines'], ['beThere', 'beThere'], ['plan', 'plan'], ['goodToKnow', 'goodToKnow']]) {
      const key = `${p.moment} ${k}`, value = JSON.stringify(p[k]), size = content.moments[p.moment][list].length;
      const past = seen[key] ??= [];
      assert.ok(!past.slice(-(size - 1)).includes(value), `${key} repeats on day ${i}`);
      past.push(value);
    }
  }
});

test('works for dates before the start and names with odd characters', () => {
  const p = pageFor(record({ name: '$& <b>' }), '2024-01-05', content);
  assert.ok(p.line && p.beThere && p.cook);
  const first = pageFor(record({ name: '$&' }), '2026-12-01', content);
  assert.ok(!JSON.stringify(first).includes('{name}'));
  assert.match(first.eyebrow, /^\$& ·/);
});

test('the week list covers the next seven days, by aisle', () => {
  const g = weekList(makeCycle(record()), '2026-12-21', content);
  assert.deepEqual(g.map(a => a.aisle), ['produce', 'meat & fish', 'dairy & eggs']);
  const names = g.flatMap(a => a.items.map(i => i.name));
  assert.equal(new Set(names).size, names.length);
  assert.ok(names.includes('turkey') && names.includes('pomegranate'));
  assert.ok(!names.includes('oats'));
});
