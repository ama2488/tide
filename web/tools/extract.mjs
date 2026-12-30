// Builds public/partner/content.json from the app's own Swift sources and the
// approved partner lines, so the page and the app never drift apart.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const root = new URL('../../', import.meta.url);
const read = p => readFileSync(new URL(p, root), 'utf8');
export const outFile = new URL('web/public/partner/content.json', root);

// What the app sends for each ask, by the words on its button.
const ASKS = Object.fromEntries([...read('Tide/Model/PartnerRecord.swift').split('enum Ask')[1].split('/// The latest ask')[0]
  .matchAll(/case \.(\w+): "([^"]+)"/g)].map(m => [m[2], m[1]]));

const curly = s => s.replace(/'/g, '’');
// The app talks to the person whose cycle it is. Here it's about them.
const THEIRS = [['what you lose', 'what’s lost'], ['before you start to lose it', 'before the bleeding starts'],
  ['if you feel good', 'if she feels good'], ['ready when you bleed', 'ready for the first day'], ['help your body absorb', 'help the body absorb'],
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
    moments[id] = {
      name, phase: need(phases[id], `${id} phase`),
      energy: Number(energy[1]), energyLabel: energy[2],
      attention: Number(attention[1]), attentionLabel: attention[2], hormoneLabel: hormones,
      palette: art.slice(1, 5).map(Number), dark: art[5] === 'true' ? 1 : 0,
      ...need(lines.moments[name], `${name} lines`),
      ...need(depth.moments[name], `${name} depth`),
      forecast: forecast(caseBody(details, id), id),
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
  const late = need(lines.moments['her own timing'], 'her own timing lines');
  return { moments, late, asks: lines.asks, checkIns: lines.checkIns, feelings, aisles, groceries,
    hormones: depth.hormones, signals: depth.signals };
}

/** How the app rates each signal of the body at this moment. */
function forecast(body, id) {
  const values = need(body.match(/forecast: \[([^\]]+)\]/), `${id} forecast`)[1].split(',').map(Number);
  return Object.fromEntries(SIGNALS.map((s, i) => [s, values[i]]));
}
// BodySignal.allCases, in order.
const SIGNALS = ['strength', 'recovery', 'metabolism', 'temperature', 'sleep', 'digestion', 'mood', 'focus', 'libido'];

const depths = { 'What’s happening': 'happening', 'How it can feel': 'canFeel', 'Mood': 'mood', 'Company': 'company',
  'The science': 'science', 'From the inside': 'inside', 'Energy': 'energyWhy', 'Attention': 'attentionWhy' };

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

// what each part of a phase is called on the page, and the columns of its table
const said = { 'Headline': 'headline', 'Under it': 'under', 'Coming up': 'coming', 'Why this happens': 'why' };
const sections = { 'Your one move': ['moves'], 'How she may be doing': ['doing'],
  'What you might notice': ['notice', 'see', 'why', 'help'], 'Three ways to show up': ['ways', 'way', 'title', 'text'],
  'Say this, not that': ['say', 'say', 'not'] };
const groups = {
  'Low': 'low', 'Anxious or irritable': 'anxious', 'Tired or slept badly': 'tired',
  'Achy': 'achy', 'Foggy': 'foggy', 'Feeling good': 'good',
};

/** A line, and whether it links to the groceries or brings up her comfort foods. */
const listed = s => { const m = / \[(list|food)\]$/.exec(s); return m ? { text: s.slice(0, m.index), [m[1]]: true } : { text: s }; };

/** "a dish: this, that; another: these" */
const dishes = s => s.split('; ').map(d => {
  const [dish, items] = need(d.match(/^([^:]+): (.+)$/), `dinner ${d}`).slice(1);
  return { dish, items: items.split(', ') };
});

function parseLines(text) {
  const moments = {}, checkIns = {}, asks = {};
  let part = null, moment = null, list = null, columns = null;
  for (const raw of text.split('\n')) {
    const line = raw.trim();
    let m;
    if (moment && /\[(list|food)\]/.test(line) && !/ \[(list|food)\]$/.test(line)) throw new Error(`a [mark] goes at the end: ${line}`);
    if ((m = line.match(/^## (.+)/))) {
      part = m[1];
      list = columns = moment = null;
      if (!/^When she/.test(part)) moment = moments[part.toLowerCase()] = {};
    } else if ((m = line.match(/^\*\*([^*]+?):\*\* (.+)/))) {
      if (m[1] === 'Dinner needs') { moment.dinner = dishes(m[2]); continue; }
      const { text, list: links } = listed(m[2]);
      moment[need(said[m[1]], `line ${m[1]}`)] = text;
      if (links) moment[`${said[m[1]]}List`] = true;
    }
    else if (moment && (m = line.match(/^\*\*([^*]+)\*\*$/))) {
      const [key, ...names] = need(sections[m[1]], `section ${m[1]}`);
      list = moment[key] = [];
      columns = names;
    } else if (part?.includes('checked in') && (m = line.match(/^\*\*([^*]+)\*\*/))) list = checkIns[need(groups[m[1]], `check-in ${m[1]}`)] = [];
    else if ((m = line.match(/^- \*\*(.+?)\*\* ?(.*)/))) list.push({ title: m[1].replace(/\.$/, ''), ...listed(m[2]) });
    else if (line.startsWith('- ')) list.push(line.slice(2));
    else if (line.startsWith('| ')) {
      const cells = line.slice(1, -1).split('|').map(c => c.trim());
      // the row of names at the top, and the rule under it
      if (/^(---|She asks|You might notice|Way|Say)$/.test(cells[0])) continue;
      if (part.includes('asks')) asks[need(ASKS[cells[0]], `ask ${cells[0]} in PartnerRecord.swift`)] = { words: cells[0], title: cells[1], text: cells[2] };
      else list.push(Object.fromEntries(columns.map((name, i) => [name, need(cells[i], `${part} ${name}`)])));
    }
  }
  return { moments, checkIns, asks };
}

export const render = () => JSON.stringify(build(), null, 1) + '\n';
if (process.argv[1] === fileURLToPath(import.meta.url)) writeFileSync(outFile, render());
