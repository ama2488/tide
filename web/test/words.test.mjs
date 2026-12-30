import test from 'node:test';
import assert from 'node:assert/strict';
import { build } from '../tools/extract.mjs';
import { pageFor, says } from '../public/partner/words.js';
import { dinnerList, weekList } from '../public/partner/groceries.js';
import { makeCycle, dayNumber, dayString } from '../public/partner/cycle.js';

const content = build();
const record = (over = {}) => ({ v: 1, name: 'june', start: '2026-12-01', cycle: 28, period: 5, grace: 10,
  feelings: [], feltOn: null, updated: '2026-12-01T09:00:00Z', ...over });
const plus = (day, n) => dayString(dayNumber(day) + n);
const note = feelings => pageFor(record({ feelings, feltOn: '2026-12-21' }), '2026-12-21', content).checkIn;

test('the day at the top', () => {
  const p = pageFor(record(), '2026-12-21', content);
  assert.equal(p.eyebrow, 'june · mid luteal · day 21');
  assert.equal(p.depthEyebrow, 'mid luteal · day 21 of 28');
  assert.equal(p.headline, 'turning inward');
  assert.deepEqual(p.coming, { title: 'her period is about 8 days away', list: true,
    text: 'some women feel the days before it strongly, and some barely notice them. a good time to stock the house.' });
  assert.equal(p.checkIn, null);
  assert.equal(p.ask, null);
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

test('an ask picks the move, on its own day only', () => {
  const on = (over, day = '2026-12-21') => pageFor(record(over), day, content);
  const asked = on({ ask: 'load', askedOn: '2026-12-21' });
  assert.equal(asked.ask, 'take something off my plate');
  assert.equal(asked.moves[0].title, 'handle dinner tonight, start to finish');
  assert.equal(on({ ask: 'load', askedOn: '2026-12-20' }).ask, null);
  // something a newer app might send
  for (const ask of ['dance', 'toString', '__proto__', 7, null]) {
    assert.equal(on({ ask, askedOn: '2026-12-21' }).ask, null);
    assert.deepEqual(on({ ask, askedOn: '2026-12-21' }).moves[0], on({}).moves[0]);
  }
});

test('every other idea is there to swap to, and tomorrow’s comes up last', () => {
  for (let i = 0; i < 34; i++) {
    const on = n => pageFor(record(), plus('2026-12-01', n), content), p = on(i), next = on(i + 1);
    const titles = p.moves.map(m => m.title), all = p.late ? content.late.moves : content.moments[p.moment].moves;
    assert.equal(new Set(titles).size, all.length);
    if (next.moment === p.moment) assert.equal(titles.at(-1), next.moves[0].title);
  }
  assert.equal(pageFor(record({ ask: 'load', askedOn: '2026-12-21' }), '2026-12-21', content).moves.length, 1);
});

test('no move comes back before its list has run out', () => {
  const seen = {};
  for (let i = 0; i < 28 * 12; i++) {
    const p = pageFor(record({ start: plus('2026-12-01', Math.floor(i / 28) * 28) }), plus('2026-12-01', i), content);
    const past = seen[p.moment] ??= [], size = content.moments[p.moment].moves.length;
    assert.ok(!past.slice(-(size - 1)).includes(p.moves[0].title), `${p.moment} repeats on day ${i}`);
    past.push(p.moves[0].title);
  }
});

test('the days ahead read right in any cycle, even a late one', () => {
  for (const [cycle, period] of [[28, 5], [21, 3], [21, 8], [24, 6], [35, 7], [45, 10], [10, 5]]) {
    for (let i = 0; i < cycle + 14; i++) {
      const p = pageFor(record({ cycle, period }), plus('2026-12-01', i), content), what = `${cycle}/${period} day ${i + 1}`;
      assert.doesNotMatch(JSON.stringify(p), /[{}]\w+[}]|undefined|NaN/, what);
      const count = /about (-?\d+) days away/.exec(p.coming.title);
      if (count) assert.ok(Number(count[1]) >= 2, `${what}: ${p.coming.title}`);
    }
  }
});

test('a late period is her own timing, for as long as it takes', () => {
  const on = (n, over) => pageFor(record(over), plus('2026-12-01', n - 1), content);
  for (const grace of [0, 10]) {
    if (grace) assert.equal(on(29, { grace }).headline, 'winding down');   // due today isn't late
    for (const n of [30, 33, 38, 39, 45, 57, 200]) {
      const p = on(n, { grace });
      assert.equal(p.headline, 'her own timing', `day ${n}`);
      assert.doesNotMatch(JSON.stringify({ ...p, late: 0, say: p.say.map(s => s.say) }).replace("\"late\":0", ""), /\d|luteal|follicular|hormone|\blate\b/, `day ${n}`);
    }
  }
  assert.equal(on(33, { ask: 'space', askedOn: '2027-01-02' }).moves[0].title, 'give her the evening');
  assert.equal(on(33, { feelings: ['low'], feltOn: '2027-01-02' }).checkIn.words, 'low');
  // the list doesn't start a new cycle by itself either
  const names = n => weekList(makeCycle(record()), plus('2026-12-01', n - 1), content).flatMap(a => a.items.map(i => i.name));
  assert.deepEqual(names(45), names(31));
});

test('her playbook comes up when it fits', () => {
  const playbook = { upset: "a hug. don't fix it.", energy: 'dinner', dont: '"you\'re just tired."', food: 'soup' };
  const on = (feelings, over, day = '2026-12-21') => pageFor(record({ playbook, feelings, feltOn: day, ...over }), day, content);
  assert.equal(on(['tired', 'low']).checkIn.note, 'june says: “when i’m upset, first: a hug. don’t fix it.”');
  assert.equal(on(['irritable']).checkIn.note, 'june says: “when i’m upset, first: a hug. don’t fix it.”');
  assert.equal(on(['sleptBadly']).checkIn.note, 'june says: “when i’m wiped out, take over: dinner”');
  assert.equal(on(['tired', 'low'], { playbook: { energy: 'dinner' } }).checkIn.note, 'june says: “when i’m wiped out, take over: dinner”');
  assert.ok(content.checkIns.good.includes(on(['happy']).checkIn.note.replace('june', '{name}')));
  assert.ok(content.checkIns.low.includes(on(['low'], { playbook: undefined }).checkIn.note));
  assert.equal(on([]).dont, '“you’re just tired.”');
  // an ask still picks the move, and a late period still has her words
  assert.equal(on(['low'], { ask: 'space', askedOn: '2026-12-21' }).moves[0].title, 'give her the evening');
  const late = on(['low'], {}, '2027-01-02');
  assert.equal(late.headline, 'her own timing');
  assert.equal(late.checkIn.note, 'june says: “when i’m upset, first: a hug. don’t fix it.”');
  assert.equal(late.dont, '“you’re just tired.”');
  // every tip is finished, on a late day too
  for (let i = 0; i < 8; i++) for (const start of ['2026-12-01', '2026-11-01']) {
    const day = plus('2026-12-10', i);
    assert.doesNotMatch(on(['happy'], { start }, day).checkIn.note, /[{}]/);
  }
  const treats = Array.from({ length: 28 * 6 }, (_, i) => on([], { start: plus('2026-12-01', Math.floor(i / 28) * 28) }, plus('2026-12-01', i)).moves[0])
    .filter(m => m.title === 'bring home her favorite treat');
  assert.ok(treats.length && treats.every(m => m.text.endsWith('go with what she loves. june says: “bring me soup”')));
});

test('a playbook answer is only ever text, whatever it is', () => {
  assert.equal(says({ playbook: { dont: '"calm down" or "relax"' } }, 'dont'), '“calm down” or “relax”');
  assert.equal(says({ playbook: { food: '$& {days} <b>' } }, 'food'), '“$& {days} <b>”');
  assert.equal(says({ playbook: { food: 'x'.repeat(999) } }, 'food').length, 202);
  for (const playbook of [null, 'x', 7, [], {}, { food: 7 }, { food: '  ' }, { food: '""' }]) assert.equal(says({ playbook }, 'food'), null);
  assert.equal(says({ playbook: {} }, 'toString'), null);
});

test('works for dates before the start and names with odd characters', () => {
  const p = pageFor(record({ name: '$& <b>' }), '2024-01-05', content);
  assert.ok(p.headline && p.moves[0].title && p.coming.title);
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

test('the grocery list has what the food card says to cook', () => {
  const small = new Set(['with', 'and', 'extra', 'for', 'tomorrow', 'a', 'big', 'pot', 'of', 'or', 'make', 'baked', 'roast', 'roasted', 'grilled',
    'soup', 'stew', 'chili', 'tacos', 'meatballs', 'herb', 'tzatziki', 'greens', 'vegetables']);
  for (const [id, m] of Object.entries(content.moments)) {
    const title = m.ways[1].title, items = m.dinner.flatMap(d => d.items).join(', ');
    for (const d of m.dinner) assert.ok(d.items.length >= 3 && title.includes(d.dish), `${id}: ${d.dish}`);
    for (const word of title.replaceAll(',', '').split(' ').filter(w => !small.has(w))) assert.ok(items.includes(word), `${id}: ${word}`);
  }
  // day 25: roast chicken and sweet potatoes, and not sweet potatoes twice
  const cycle = makeCycle(record()), dinner = dinnerList(cycle, '2026-12-25', content);
  assert.deepEqual(dinner[0].items.slice(0, 2), ['chicken', 'sweet potatoes']);
  const rest = weekList(cycle, '2026-12-25', content, dinner).flatMap(a => a.items.map(i => i.name));
  assert.ok(!rest.some(n => n.includes('sweet potato') || n.includes('chicken')) && rest.length > 5);
  assert.deepEqual(dinnerList(cycle, '2027-01-03', content), []);
});
