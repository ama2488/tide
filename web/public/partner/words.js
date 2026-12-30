// Everything the page says on a given day.
import { makeCycle, dayNumber } from './cycle.js';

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

/** Her own answer from "how to help me", or null. It's plain text like the name, and may come from any app version. */
function answer(record, id) {
  const all = record.playbook;
  if (!all || typeof all !== 'object' || !Object.hasOwn(all, id) || typeof all[id] !== 'string') return null;
  const words = all[id].replace(/\s+/g, ' ').trim().replace(/^"([^"]*)"$/, '$1').slice(0, 200).trim()
    .replace(/'/g, '’').replace(/(^|[\s(])"/g, '$1“').replace(/"/g, '”');
  return words || null;
}

// someone who already quoted their own words doesn't need it twice
const quote = words => /[“”]/.test(words) ? words : `“${words}”`;

export function says(record, id) {
  const words = answer(record, id);
  return words && quote(words);
}

/** Which answer goes with a check-in, and the question it finishes. */
const ANSWERS = [
  ['upset', ['low', 'anxious', 'irritable'], 'when i’m upset, first:'],
  ['energy', ['tired', 'sleptBadly'], 'when i’m wiped out, take over:'],
];
function answerFor(record, felt) {
  for (const [id, when, lead] of ANSWERS) {
    const words = when.some(f => felt.includes(f)) && answer(record, id);
    if (words) return `${record.name} says: ${quote(`${lead} ${words}`)}`;
  }
  return null;
}

function checkIn(record, day, content) {
  if (record.feltOn !== day) return null;
  // in the app's own order; anything a newer app sends that we don't know is left out
  const felt = Object.keys(content.feelings).filter(f => record.feelings.includes(f));
  const group = GROUPS.find(([, ids]) => ids.some(id => felt.includes(id)));
  if (!group) return null;
  const notes = content.checkIns[group[0]];
  return { words: list(felt.map(f => content.feelings[f])), 
    note: answerFor(record, felt) ?? notes[wrap(dayNumber(day), notes.length)].replaceAll('{name}', () => record.name) };
}

/** What she's asking for today, if the app sent one this page knows. */
function askFor(record, day, content) {
  if (record.askedOn !== day || !Object.hasOwn(content.asks, record.ask)) return null;
  return content.asks[record.ask];
}

/** The first sentence is the headline, and the rest goes under it. */
function split(text) {
  const [, title, rest = ''] = /^(.+?)\.(?: (.+))?$/.exec(text);
  return { title, text: rest };
}

/** Today's move, then the others to swap it for. Tomorrow's comes last, so it's still new tomorrow. */
function movesFrom(all, index) {
  const at = i => all[wrap(index + i, all.length)];
  return [at(0), ...Array.from({ length: Math.max(0, all.length - 2) }, (_, i) => at(i + 2)), ...(all.length > 1 ? [at(1)] : [])];
}

/** Her period is later than expected: no day count, no phase, and nothing that guesses at her body. */
function latePage(record, day, content, cycle) {
  const m = content.late, note = checkIn(record, day, content), ask = askFor(record, day, content);
  return {
    late: true, eyebrow: record.name, depthEyebrow: record.name, headline: m.headline, under: m.under,
    checkIn: note, dont: says(record, 'dont'), ask: ask && ask.words,
    moves: ask ? [{ title: ask.title, text: ask.text }] : movesFrom(m.moves, dayNumber(day)),
    coming: split(m.coming), ways: m.ways, say: m.say, stale: cycle.isStale(day),
  };
}

export function pageFor(record, day, content) {
  const cycle = makeCycle(record);
  if (cycle.isLate(day)) return latePage(record, day, content, cycle);
  const n = cycle.cycleDay(day);
  const id = cycle.moment(n);
  const m = content.moments[id];
  const range = cycle.days(id);
  const index = cycle.cycleIndex(day) * (range ? range[1] - range[0] + 1 : 1) + cycle.dayInMoment(day);

  const say = s => s.replaceAll('{days}', cycle.daysUntilPeriod(day)).replaceAll('{ovulation}', cycle.ovulationDay - n)
    .replaceAll('{name}', () => record.name);
  const food = answer(record, 'food');
  const item = i => ({ ...i, title: say(i.title), text: say(i.text) + (i.food && food ? ` ${record.name} says: ${quote(`bring me ${food}`)}` : '') });
  const note = checkIn(record, day, content), ask = askFor(record, day, content);
  const [energy, attention, hormones] = m.doing;

  return {
    moment: id,
    eyebrow: `${record.name} · ${m.name} · day ${n}`,
    depthEyebrow: `${m.name} · day ${n}${n > cycle.cycle ? '' : ` of ${cycle.cycle}`}`,
    phase: m.phase,
    momentName: m.name,
    headline: m.headline,
    under: say(m.under),
    checkIn: note,
    dont: says(record, 'dont'),
    ask: ask && ask.words,
    moves: ask ? [{ title: ask.title, text: ask.text }] : movesFrom(m.moves, index).map(item),
    energy: { level: m.energy, label: m.energyLabel, why: say(m.energyWhy), ...energy },
    attention: { level: m.attention, label: m.attentionLabel, why: say(m.attentionWhy), ...attention },
    hormones,
    coming: { ...split(say(m.coming)), list: m.comingList },
    notice: m.notice,
    ways: m.ways,
    say: m.say,
    why: say(m.why),
    mood: m.mood,
    company: m.company,
    happening: say(m.happening),
    science: say(m.science),
    canFeel: say(m.canFeel),
    inside: say(m.inside),
    stale: cycle.isStale(day),
  };
}
