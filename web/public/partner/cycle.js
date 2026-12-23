// The app's cycle math (CycleCalendar.swift), day for day. Days are plain
// "yyyy-MM-dd" strings, so time zones and clock changes can't shift them.

export const MOMENTS = ['firstDay', 'menstrual', 'endOfBleed', 'intoFollicular', 'earlyFollicular',
  'lateFollicular', 'intoOvulation', 'ovulation', 'intoLuteal', 'earlyLuteal', 'midLuteal',
  'lateLuteal', 'beforeBleeding'];

/** Whole days since 1970-01-01. */
export function dayNumber(day) {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(day);
  if (!m) throw new Error('bad day');
  return Date.UTC(+m[1], m[2] - 1, +m[3]) / 864e5;
}

export const dayString = number => new Date(number * 864e5).toISOString().slice(0, 10);

/** Today, by this phone's own clock. */
export function today(now = new Date()) {
  const p = n => String(n).padStart(2, '0');
  return `${now.getFullYear()}-${p(now.getMonth() + 1)}-${p(now.getDate())}`;
}

export function makeCycle({ start, cycle, period, grace = 0 }) {
  const first = dayNumber(start);
  const length = Math.max(1, cycle);
  const ovulationDay = Math.max(period + 2, cycle - 14);

  const since = day => dayNumber(day) - first;
  const cycleDay = day => {
    const diff = since(day);
    if (diff >= length && diff < length + grace) return diff + 1;
    return ((diff % length) + length) % length + 1;
  };

  const phase = n => n <= period ? 'menstrual'
    : n < ovulationDay - 1 ? 'follicular'
      : n <= ovulationDay + 1 ? 'ovulatory' : 'luteal';
  const isLate = n => phase(n) === 'luteal' && n > cycle - 5;
  const window = n => {
    const p = phase(n);
    return p !== 'luteal' ? p : isLate(n) ? 'lateLuteal' : 'earlyLuteal';
  };

  const moment = n => {
    switch (phase(n)) {
      case 'menstrual': return n <= 1 ? 'firstDay' : n >= period ? 'endOfBleed' : 'menstrual';
      case 'follicular': {
        const a = period + 1, b = ovulationDay - 2;
        if (n === a) return 'intoFollicular';
        return n - a <= Math.trunc((b - a + 1) / 2) ? 'earlyFollicular' : 'lateFollicular';
      }
      case 'ovulatory': return n < ovulationDay ? 'intoOvulation' : 'ovulation';
      default: {
        if (n >= cycle) return 'beforeBleeding';
        if (isLate(n)) return 'lateLuteal';
        const a = ovulationDay + 2;
        if (n === a) return 'intoLuteal';
        const span = (cycle - 4) - (a + 1);
        return n - (a + 1) < Math.trunc(span / 2) ? 'earlyLuteal' : 'midLuteal';
      }
    }
  };

  /** First and last cycle day of a moment, or null when this cycle skips it. */
  const days = id => {
    let a = 0, b = 0;
    for (let n = 1; n <= cycle; n++) if (moment(n) === id) { a ||= n; b = n; }
    return a ? [a, b] : null;
  };

  const daysUntilPeriod = day => cycle - cycleDay(day) + 1;
  const periodLine = day => {
    const n = cycleDay(day), left = daysUntilPeriod(day);
    if (phase(n) === 'menstrual') return `period day ${n}`;
    if (left < -1) return `running ${-left} days long`;
    if (left === -1) return 'running a day long';
    if (left === 0) return 'period due today';
    if (left === 1) return 'period likely tomorrow';
    return `period in ~${left} days`;
  };

  return {
    cycle, period, ovulationDay, cycleDay, phase, window, moment, days, daysUntilPeriod, periodLine,
    /** A whole cycle and its grace days have gone by with no new period. */
    isStale: day => since(day) >= length + grace,
    /** The day it was due has come and gone. Its own check, since cycleDay starts over after the grace days. */
    isLate: day => since(day) > length,
    /** Which day of its moment this is, 0 for the first. */
    dayInMoment: day => {
      const n = cycleDay(day), range = days(moment(n));
      return Math.max(0, n - (range ? range[0] : n));
    },
    /** Counts up by one each cycle, so the words carry on instead of starting over. */
    cycleIndex: day => Math.round((dayNumber(day) - cycleDay(day) + 1 - 11323) / length),
  };
}
