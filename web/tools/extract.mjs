// Builds public/partner/content.json from the app's own Swift sources and the
// approved partner lines, so the page and the app never drift apart.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const root = new URL('../../', import.meta.url);
const read = p => readFileSync(new URL(p, root), 'utf8');
export const outFile = new URL('web/public/partner/content.json', root);

const curly = s => s.replace(/'/g, '’');
// The app talks to the person whose cycle it is. Here it's about them.
const THEIRS = [['what you lose', 'what’s lost'], ['before you start to lose it', 'before the bleeding starts'],
  ['if you feel good', 'if they feel good'], ['ready when you bleed', 'ready for the first day'], ['help your body absorb', 'help the body absorb'],
  ['on your gut', 'on the gut'], ['settles your gut', 'settles the gut'], ['your liver', 'the liver']];
const theirs = s => THEIRS.reduce((t, [yours, ours]) => t.replace(yours, ours), curly(s));
const need = (value, what) => {
  if (value === undefined || value === null || value.length === 0) throw new Error(`missing ${what}`);
  return value;
};

/** The body of `case .name:` inside a slice of Swift, up to the next case. */
function caseBody(source, name) {
  const m = source.match(new RegExp(`case \\.${name}:([\\s\\S]*?)(?=\\n\\s*case \\.|\\n    \\}\\n|$)`));
  return need(m && m[1], `case .${name}`);
}

export function build() {
  const momentSwift = read('Tide/Model/Moment.swift');
  const library = read('Tide/Model/MomentLibrary.swift');
  const mealsSwift = read('Tide/Model/MealIdeas.swift');
  const groceriesSwift = read('Tide/Model/Groceries.swift');
  const checkInSwift = read('Tide/Model/CheckIn.swift');

  const names = [...momentSwift.slice(0, momentSwift.indexOf('var phase')).matchAll(/case \.(\w+): "([^"]+)"/g)];
  const phases = {};
  for (const m of momentSwift.matchAll(/case ((?:\.\w+(?:, )?)+): \.(menstrual|follicular|ovulatory|luteal)\n/g)) {
    for (const id of m[1].match(/\w+/g)) phases[id] = m[2];
  }

  const details = read('Tide/Model/MomentDetails.swift');
  const depth = parseDepth(read('web/content/partner-depth.md'));
  const lines = parseLines(read('web/content/partner-lines.md'));
  const moments = {};
  for (const [, id, name] of names) {
    const start = need(library.match(new RegExp(`static let ${id} = MomentContent\\(`)), `${id} content`).index;
    const next = library.indexOf('= MomentContent(', start + 40);
    const body = library.slice(start, next < 0 ? undefined : next);
    const energy = need(body.match(/energy: ([\d.]+), energyLabel: "([^"]+)"/), `${id} energy`);
    const attention = need(body.match(/attention: ([\d.]+), attentionLabel: "([^"]+)"/), `${id} attention`);
    const hormones = need(body.match(/hormoneLabel: "([^"]+)"/), `${id} hormones`)[1];
    const art = need(body.match(/palette\((0x\w+), (0x\w+), (0x\w+), (0x\w+)\),\s*lightText: (true|false)/), `${id} palette`);
    const dinner = need(caseBody(mealsSwift, id).match(/dinner: \[([\s\S]*?)\],\n/), `${id} dinner`)[1];
    moments[id] = {
      name, phase: need(phases[id], `${id} phase`),
      energy: Number(energy[1]), energyLabel: energy[2],
      attention: Number(attention[1]), attentionLabel: attention[2], hormoneLabel: hormones,
      palette: art.slice(1, 5).map(Number), dark: art[5] === 'true' ? 1 : 0,
      dinners: [...dinner.matchAll(/m\("([^"]+)", "([^"]+)"\)/g)].map(d => ({ title: curly(d[1]), text: theirs(d[2]) })),
      ...need(lines.moments[name], `${name} lines`),
      ...need(depth.moments[name], `${name} depth`),
      ...detail(caseBody(details, id), id),
    };
  }

  const feelings = Object.fromEntries(
    [...checkInSwift.slice(checkInSwift.indexOf('var word'), checkInSwift.indexOf('var needs'))
      .matchAll(/case \.(\w+): "([^"]+)"/g)].map(m => [m[1], m[2]]));

  const aisles = Object.fromEntries([...groceriesSwift.matchAll(/case \.(\w+): "([^"]+)"/g)].map(m => [m[1], m[2]]));
  const groceries = {};
  for (const w of ['menstrual', 'follicular', 'ovulatory', 'earlyLuteal', 'lateLuteal']) {
    groceries[w] = [...caseBody(groceriesSwift.slice(0, groceriesSwift.indexOf('static func seeds')), w)
      .matchAll(/g\(\.(\w+), "([^"]+)", "([^"]+)"\)/g)].map(m => ({ aisle: m[1], name: curly(m[2]), why: theirs(m[3]) }));
  }
  return { moments, checkIns: lines.checkIns, feelings, aisles, groceries,
    hormones: depth.hormones, signals: depth.signals };
}

// Things the app says to the person themselves, which stay between them and it.
const PRIVATE = /libido|cervical|twinge/;

/** The numbers and short words from the app's own dive deeper page. */
function detail(body, id) {
  const strings = s => [...s.matchAll(/"([^"]+)"/g)].map(m => theirs(m[1]));
  const words = key => strings(need(body.match(new RegExp(`${key}: \\[([^\\]]*)\\]`)), `${id} ${key}`)[1]);
  const forecast = need(body.match(/forecast: \[([^\]]+)\]/), `${id} forecast`)[1].split(',').map(Number);
  return {
    forecast: Object.fromEntries(SIGNALS.map((s, i) => [s, forecast[i]])),
    plate: ['protein', 'carbs', 'fats', 'calories'].map(k => [k, need(body.match(new RegExp(`${k}: \\.(\\w+)`)), `${id} ${k}`)[1]]),
    nutrients: [...body.matchAll(/N\(name: "([^"]+)", foods: \[([^\]]+)\]\)/g)].map(m => ({ name: m[1], foods: strings(m[2]) })),
    intensity: Number(need(body.match(/intensity: ([\d.]+)/), `${id} intensity`)[1]),
    bestFor: words('bestFor'),
    expect: words('expect').filter(w => !PRIVATE.test(w)),
  };
}
// BodySignal.allCases, in order. The ninth, libido, is private.
const SIGNALS = ['strength', 'recovery', 'metabolism', 'temperature', 'sleep', 'digestion', 'mood', 'focus'];

const depths = { 'The science': 'science', 'From the inside': 'inside', 'Energy': 'energyWhy',
  'Attention': 'attentionWhy', 'Why be there': 'whyBeThere',
  'Why this food': 'whyCook', 'Why these plans': 'whyPlan' };

function parseDepth(text) {
  const out = { moments: {}, hormones: {}, signals: {} };
  let into = null, current = null;
  for (const line of text.split('\n')) {
    let m;
    if (line.startsWith('## ')) into = { '## Hormones': out.hormones, '## The body': out.signals }[line] ?? null;
    else if ((m = line.match(/^### (.+)/))) current = out.moments[m[1].toLowerCase()] = {};
    else if ((m = line.match(/^\*\*(.+?):\*\* (.+)/))) current[need(depths[m[1]], `depth ${m[1]}`)] = m[2];
    else if ((m = line.match(/^- \*\*(.+?)\.\*\* (.+)/))) into[m[1].toLowerCase()] = m[2];
  }
  return out;
}

const sections = { 'The line': 'lines', 'Be there': 'beThere', 'Plan': 'plan', 'Good to know': 'goodToKnow' };
const groups = {
  'Low': 'low', 'Anxious or irritable': 'anxious', 'Tired or slept badly': 'tired',
  'Achy': 'achy', 'Foggy': 'foggy', 'Feeling good': 'good',
};

function parseLines(text) {
  const moments = {}, checkIns = {};
  let current = null, list = null;
  for (const raw of text.split('\n')) {
    const line = raw.trim();
    let m;
    if ((m = line.match(/^### (.+?) \(day/))) current = moments[m[1].toLowerCase()] = {};
    else if (line.startsWith('## ')) current = null;
    else if ((m = line.match(/^\*\*What’s happening:\*\* (.+)/))) current.happening = m[1];
    else if ((m = line.match(/^\*\*How it can feel:\*\* (.+)/))) current.canFeel = m[1];
    else if ((m = line.match(/^\*\*Mood:\*\* (.+?) · \*\*Company:\*\* (.+)/))) { current.mood = m[1]; current.company = m[2]; }
    else if ((m = line.match(/^\*\*([^*]+)\*\*/)) && !line.startsWith('- ')) {
      if (current) list = current[need(sections[m[1]], `section ${m[1]}`)] = [];
      else list = checkIns[need(groups[m[1]], `check-in ${m[1]}`)] = [];
    } else if ((m = line.match(/^- \*\*(.+?)\*\* ?(.*)/))) list.push({ title: m[1].replace(/\.$/, ''), text: m[2] });
    else if (line.startsWith('- ')) list.push(line.slice(2));
  }
  return { moments, checkIns };
}

export const render = () => JSON.stringify(build(), null, 1) + '\n';
if (process.argv[1] === fileURLToPath(import.meta.url)) writeFileSync(outFile, render());
