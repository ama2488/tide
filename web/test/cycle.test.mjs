import test from 'node:test';
import assert from 'node:assert/strict';
import { makeCycle, today, dayNumber, dayString } from '../public/partner/cycle.js';

const make = (over = {}) => makeCycle({ start: '2026-11-01', cycle: 28, period: 5, grace: 0, ...over });
const plus = (day, n) => dayString(dayNumber(day) + n);

test('counts, wraps and looks back like the app', () => {
  const c = make();
  assert.equal(c.cycleDay('2026-11-01'), 1);
  assert.equal(c.cycleDay('2026-11-28'), 28);
  assert.equal(c.cycleDay('2026-11-29'), 1);
  assert.equal(c.cycleDay('2027-01-01'), 6);
  assert.equal(c.cycleDay('2026-10-31'), 28);
  assert.equal(c.ovulationDay, 14);
});

test('the moments of a typical cycle', () => {
  const c = make();
  const expected = { firstDay: [1, 1], menstrual: [2, 4], endOfBleed: [5, 5], intoFollicular: [6, 6],
    earlyFollicular: [7, 9], lateFollicular: [10, 12], intoOvulation: [13, 13], ovulation: [14, 15],
    intoLuteal: [16, 16], earlyLuteal: [17, 19], midLuteal: [20, 23], lateLuteal: [24, 27], beforeBleeding: [28, 28] };
  for (const [id, r] of Object.entries(expected)) assert.deepEqual(c.days(id), r, id);
});

test('late periods keep counting through the grace days, then go stale', () => {
  const c = make({ grace: 10 });
  const on = n => plus('2026-11-01', n - 1);
  assert.equal(c.moment(c.cycleDay(on(31))), 'beforeBleeding');
  assert.equal(c.periodLine(on(28)), 'period likely tomorrow');
  assert.equal(c.periodLine(on(29)), 'period due today');
  assert.equal(c.periodLine(on(30)), 'running a day long');
  assert.equal(c.periodLine(on(31)), 'running 2 days long');
  assert.equal(c.cycleDay(on(38)), 38);
  assert.equal(c.isStale(on(38)), false);
  assert.equal(c.cycleDay(on(39)), 11);
  assert.equal(c.isStale(on(39)), true);
});

test('no day is skipped or repeated when the clocks change', () => {
  const c = make({ start: '2026-03-01' });
  for (let n = 1; n <= 28; n++) assert.equal(c.cycleDay(plus('2026-03-01', n - 1)), n);
});

test('today is the local day, not the UTC one', () => {
  assert.equal(today(new Date(2026, 11, 22, 23, 59)), '2026-12-22');
  assert.equal(today(new Date(2026, 11, 22, 0, 1)), '2026-12-22');
});
