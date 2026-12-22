// Everything the page says on a given day.
import { makeCycle, dayNumber } from './cycle.js';

const SEASONS = { menstrual: 'inner winter', follicular: 'inner spring', ovulatory: 'inner summer', luteal: 'inner autumn' };
const wrap = (i, n) => ((i % n) + n) % n;

/** Which check-in note fits, first match first. */
const GROUPS = [
  ['low', ['low']],
  ['anxious', ['anxious', 'irritable']],
  ['tired', ['tired', 'sleptBadly']],
  ['achy', ['cramps', 'achy', 'headache', 'bloated']],
  ['foggy', ['foggy']],
  ['good', ['energized', 'calm', 'rested', 'clear', 'strong', 'happy', 'good']],
];

function list(words) {
  if (words.length < 3) return words.join(' and ');
  return `${words.slice(0, -1).join(', ')} and ${words.at(-1)}`;
}

function checkIn(record, day, content) {
  if (record.feltOn !== day) return null;
  // in the app's own order; anything a newer app sends that we don't know is left out
  const felt = Object.keys(content.feelings).filter(f => record.feelings.includes(f));
  const group = GROUPS.find(([, ids]) => ids.some(id => felt.includes(id)));
  if (!group) return null;
  const notes = content.checkIns[group[0]];
  return { words: list(felt.map(f => content.feelings[f])), note: notes[wrap(dayNumber(day), notes.length)] };
}

export function pageFor(record, day, content) {
  const cycle = makeCycle(record);
  const n = cycle.cycleDay(day);
  const id = cycle.moment(n);
  const m = content.moments[id];
  const range = cycle.days(id);
  const inMoment = cycle.dayInMoment(day);
  const index = cycle.cycleIndex(day) * (range ? range[1] - range[0] + 1 : 1) + inMoment;

  const say = s => s.replaceAll('{name}', () => record.name);
  const item = i => ({ title: say(i.title), text: say(i.text) });
  const pick = items => items[wrap(index, items.length)];
  const note = checkIn(record, day, content);

  return {
    moment: id,
    eyebrow: n > cycle.cycle ? `${record.name} · day ${n}` : `${record.name} · day ${n} of ${cycle.cycle}`,
    depthEyebrow: `day ${n}${n > cycle.cycle ? '' : ` of ${cycle.cycle}`} · ${SEASONS[m.phase]}`,
    phase: m.phase,
    momentName: m.name,
    periodLine: cycle.periodLine(day),
    line: say(pick(m.lines)),
    checkIn: note && { words: note.words, note: say(note.note) },
    happening: say(m.happening),
    canFeel: say(m.canFeel),
    energy: { level: m.energy, label: m.energyLabel, why: say(m.energyWhy) },
    attention: { level: m.attention, label: m.attentionLabel, why: say(m.attentionWhy) },
    hormones: { label: m.hormoneLabel },
    mood: m.mood,
    company: m.company,
    beThere: item(pick(m.beThere)),
    // the first of the two dinners the app shows that day
    cook: m.dinners[(inMoment * 2) % m.dinners.length],
    plan: item(pick(m.plan)),
    goodToKnow: item(pick(m.goodToKnow)),
    science: say(m.science),
    inside: say(m.inside),
    expect: m.expect,
    why: { beThere: say(m.whyBeThere), cook: say(m.whyCook), plan: say(m.whyPlan) },
    plate: m.plate,
    nutrients: m.nutrients,
    movement: { level: m.intensity, bestFor: m.bestFor },
    all: { cook: m.dinners, beThere: m.beThere.map(item), plan: m.plan.map(item), goodToKnow: m.goodToKnow.map(item) },
    stale: cycle.isStale(day),
  };
}
