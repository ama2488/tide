import { parseLink, open as unscramble, BadRecord } from './crypto.js';
import { makeCycle, today } from './cycle.js';
import { pageFor, says } from './words.js';
import { speak, speakAll } from './pronouns.js';
import { dinnerList, weekList } from './groceries.js';
import { svg, energyOrb, attentionOrb, hormoneWisp, tickCircle } from './art.js';
import { paintState } from './paint-state.js';
import { PAINT } from './palette.js';
import { paint } from './painting.js';
import { makeCharts } from './charts.js';
import { mountHero } from './hero.js';

const $ = id => document.getElementById(id);
const night = matchMedia('(prefers-color-scheme: dark)');
let written, content, record, shownDay;   // the words as written, and as said about this person

// Every word goes in as plain text, so nothing in a record can become markup.
const put = (id, text) => { $(id).textContent = text; };
function make(tag, className, text) {
  const el = document.createElement(tag);
  if (className) el.className = className;
  if (text !== undefined) el.textContent = text;
  return el;
}

// MARK: the link

// Added to an Android home screen, the page opens without the private part of
// its address, so this phone's browser remembers the last link that worked.
// The key never goes in the manifest: phones may send that to Google.
const LINK = 'tidaily.link';
const remember = hash => { try { localStorage.setItem(LINK, hash); } catch { /* private window: this visit only */ } };
const remembered = () => { try { return localStorage.getItem(LINK); } catch { return null; } };

// iPhones keep the whole address on their own, and with a manifest they'd open
// the bare one, in a new space that remembers nothing. So they don't get one.
if (/Android|Chrome\//.test(navigator.userAgent)) {
  const manifest = document.createElement('link');
  manifest.rel = 'manifest';
  manifest.href = 'app.webmanifest';
  document.head.append(manifest);
}

// MARK: getting the record

class NotShared extends Error {}

async function fetchRecord(link) {
  const res = await fetch('/api/partner', {
    method: 'POST', cache: 'no-store', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ op: 'get', id: link.id }),
  });
  if (res.status === 404) throw new NotShared();
  if (!res.ok) throw new Error(`relay ${res.status}`);
  return unscramble((await res.json()).blob, link);
}

function say(text, canRetry = false) {
  put('message-text', text);
  $('retry').hidden = !canRetry;
  $('message').hidden = false;
  $('page').hidden = true;
  for (const d of document.querySelectorAll('dialog[open]')) d.close();
}

let latest = 0;
async function refresh() {
  const hash = location.hash || remembered();
  const mine = ++latest, link = parseLink(hash);
  if (!link) { record = null; return say('this link looks incomplete. ask for it to be sent again.'); }
  try {
    written ??= await fetch('content.json').then(r => { if (!r.ok) throw new Error('content'); return r.json(); });
    for (const [id, moment] of Object.entries(written.moments)) moment.palette = PAINT[id];
    const next = await fetchRecord(link);
    if (mine !== latest) return;
    record = next;
    remember(hash);
    content = speakAll(written, record.pronouns);
    show();
  } catch (error) {
    if (mine !== latest) return;
    if (error instanceof NotShared) { record = null; say('this page isn’t being shared right now.'); }
    else if (error instanceof BadRecord) { record = null; say('this link can’t open the page. ask for it to be sent again.'); }
    // no signal: keep what's already on screen, for whichever day it is now
    else if (record) show();
    else say('can’t reach tidaily. check your connection and try again.', true);
  }
}

// MARK: showing the day

// A wash of today's sky for the pages that open over this one. It's painted
// once, ahead of time and as tall as the screen, so opening one only has to
// show words.
let washed, wash;
function paintSheets() {
  if (!record || $('page').hidden) return;
  const cycle = makeCycle(record), state = paintState(cycle, paintDay(cycle), content);
  const width = $('page').clientWidth, height = Math.max(screen.height, innerHeight), scale = Math.min(devicePixelRatio || 1, 2);
  const key = JSON.stringify([state, width, height, night.matches, scale]);
  if (key === washed) return;
  washed = key;
  const canvas = document.createElement('canvas');
  paint(canvas, { state, width, height, skyHeight: 430, night: night.matches, scale, sheet: true });
  // a plain picture behind the words: iPhones can lose a live canvas when a
  // page closes and opens again
  canvas.toBlob(blob => {
    if (key !== washed || !blob) return;
    const old = wash, page = document.documentElement.style;
    wash = URL.createObjectURL(blob);
    page.setProperty('--wash', `url("${wash}")`);
    page.setProperty('--wash-size', `${width}px ${height}px`);
    if (old) setTimeout(() => URL.revokeObjectURL(old), 5000);
  }, 'image/jpeg', .92);
}

/** The day the pictures show. A late period keeps the last day's, instead of starting a new cycle. */
const paintDay = cycle => cycle.isLate(shownDay) ? cycle.cycle : cycle.cycleDay(shownDay);

function show() {
  shownDay = today();
  const p = pageFor(record, shownDay, content);
  $('message').hidden = true;
  $('page').hidden = false;

  put('eyebrow', p.eyebrow);
  put('headline', p.headline);
  put('under', p.under);
  $('stale').hidden = !p.stale;
  // one card for whatever she sent today. an ask already picks his move, so it needs no note
  $('felt').hidden = !p.checkIn && !p.ask;
  if (p.checkIn) {
    put('felt-who', `${record.name} checked in today`);
    put('felt-words', p.checkIn.words);
    put('felt-note', p.ask ? `what would help: “${p.ask}”` : p.checkIn.note);
  } else if (p.ask) {
    put('felt-who', `from ${record.name}, today`);
    put('felt-words', `“${p.ask}”`);
    put('felt-note', '');
  }
  showMove(p);
  put('coming', p.coming.title);
  put('coming-text', p.coming.text);
  $('coming-list').hidden = !p.coming.list;
  put('doing-title', speak('how she may be doing', record.pronouns));
  put('footer-tells', speak('what she tells you always wins.', record.pronouns));
  put('footer-name', record.name);

  showCloser(p);
  $('doing-part').hidden = Boolean(p.late);
  $('doing').replaceChildren(...(p.late ? [] : doing(p)));
  showGroceries();
  repaintAll();
}

// MARK: his one move, and swapping it. The one he lands on stays on this phone, for today.

const MOVE = 'tidaily.move';
let landedOn = null;
const landed = () => { try { return localStorage.getItem(MOVE); } catch { return landedOn; } };
function showMove(p) {
  const key = m => `${shownDay} ${m.title}`, saved = landed();
  const at = Math.max(0, p.moves.findIndex(m => key(m) === saved)), move = p.moves[at];
  put('move', move.title);
  put('move-text', move.text);
  $('move-list').hidden = !move.list;
  // she asked for something: that's the move
  $('another').hidden = p.moves.length < 2;
  $('another').onclick = () => {
    const button = $('another'), before = button.getBoundingClientRect().top;
    landedOn = key(p.moves[(at + 1) % p.moves.length]);
    try { localStorage.setItem(MOVE, landedOn); } catch { /* private window: this visit only */ }
    showMove(p);
    // a longer or shorter idea shouldn't slide the button out from under his thumb
    scrollBy(0, button.getBoundingClientRect().top - before);
    if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
      for (const id of ['move', 'move-text']) $(id).animate([{ opacity: 0 }, {}], { duration: 350, easing: 'ease-out' });
    }
  };
}

function chapter(title, note) {
  const head = make('div', 'chapter');
  head.append(make('h4', 'label', title));
  if (note) head.append(make('p', 'note', note));
  return head;
}

const art = {
  energy: p => energyOrb(p.energy.level),
  attention: p => attentionOrb(p.attention.level, accent()),
  hormones: () => { const cycle = makeCycle(record); return hormoneWisp(cycle, content, paintDay(cycle)); },
};
/** The color the app picks out of today's painting. */
function accent() {
  const cycle = makeCycle(record), [, second] = paintState(cycle, paintDay(cycle), content).hexes;
  return `#${second.toString(16).padStart(6, '0')}`;
}

/** Energy and attention, side by side with what's behind them. */
function orbs(p) {
  const el = make('div', 'orbs');
  el.append(...['energy', 'attention'].map(id => {
    const box = make('button');
    box.append(art[id](p), make('span', 'label', id === 'attention' ? id : `${id} · ${p[id].label}`), make('span', 'detail', p[id].why));
    box.addEventListener('click', () => openReading(id, p));
    return box;
  }));
  return el;
}

/** The app's words for attention, said plainly to someone else. */
const FOCUS = {
  'inward': 'mostly on herself',
  'mostly inward': 'more on herself than on plans',
  'balanced': 'half on people, half on herself',
  'mostly outward': 'more on people and plans',
  'outward': 'on people and plans',
};

function openReading(id, p) {
  if (id === 'hormones') return charts.curves();
  const big = make('div', 'big-orb'), today = [make('p', 'label across', 'today'), make('p', 'about', p[id].why)];
  big.append(art[id](p));
  if (id === 'energy') return charts.energy(big, ...today);
  const say = s => speak(s, record.pronouns);
  openDetail(say('where her attention is'), big, make('p', 'value', say(FOCUS[p[id].label])),
    make('p', 'about', say('the bigger the glow, the more she’s up for people and plans.')),
    ...today, make('p', 'label across', say('her mood')), make('p', 'about', `${p.mood}.`),
    make('p', 'label across', 'company'), make('p', 'about', `${p.company}.`));
}

/** Energy, attention and hormones, in words. Each opens what's behind it. */
function doing(p) {
  return ['energy', 'attention', 'hormones'].map(id => {
    const button = make('button', 'do'), words = make('span');
    words.append(make('b', '', p[id].title), make('span', 'detail', p[id].text));
    button.append(art[id](p), words);
    button.addEventListener('click', () => openReading(id, p));
    return button;
  });
}

/** Opens a pop-up and pins the page behind it. Phones scroll that page once a pop-up runs out. */
let heldAt = null;
function open(dialog) {
  if (heldAt === null) {
    const root = document.documentElement, bar = innerWidth - root.clientWidth;
    heldAt = scrollY;
    // a pinned page takes up no room, and a home screen app on an iPhone stops
    // short of the bottom of the screen when there's too little page to fill it
    root.style.minHeight = `${root.scrollHeight}px`;
    Object.assign(document.body.style, { position: 'fixed', top: `${-heldAt}px`, left: '0', right: `${bar}px` });
  }
  dialog.showModal();
}
for (const d of document.querySelectorAll('dialog')) d.addEventListener('close', () => {
  if (heldAt === null || document.querySelector('dialog[open]')) return;
  Object.assign(document.body.style, { position: '', top: '', left: '', right: '' });
  document.documentElement.style.minHeight = '';
  scrollTo(0, heldAt);
  heldAt = null;
});

function openDetail(title, ...parts) {
  put('detail-title', title);
  $('detail-body').replaceChildren(...parts);
  open($('detail'));
  $('detail').querySelector('.sheet').scrollTop = 0;
}

// MARK: how to show up this week. What to do first, the science after.

const WAYS = ['var(--rust)', 'var(--ochre)', 'var(--sage)'];
function group(name, ...lines) {
  const el = make('div', name);
  el.append(...lines.map(([tag, className, text]) => make(tag, className, text)));
  return el;
}

let closerFor, charts;
function showCloser(p) {
  // nothing new since last time: leave the page as it was
  const key = JSON.stringify([shownDay, record]);
  if (key === closerFor) return;
  closerFor = key;
  const cycle = makeCycle(record);
  charts = makeCharts({ cycle, content, today: paintDay(cycle), say: s => s.replaceAll('{name}', () => record.name), open: openDetail });
  put('closer-eyebrow', p.depthEyebrow);
  $('closer-body').replaceChildren(
    ...(p.late ? [] : [make('h3', '', 'what you might notice'),
      ...p.notice.map(n => group('see', ['h4', '', n.see], ['p', 'detail', n.why], ['p', 'help', n.help]))]),
    make('h3', '', 'three ways to show up'),
    ...p.ways.map((w, i) => {
      const card = group('slab', ['p', 'label', w.way], ['h4', '', w.title], ['p', 'detail', w.text]);
      card.style.setProperty('--tint', WAYS[i]);
      if (w.way.startsWith('feed ')) {
        const list = make('button', 'link list', 'the grocery list →');
        list.id = 'food-list';
        list.addEventListener('click', () => openSheet('groceries'));
        card.append(list);
      }
      return card;
    }),
    make('h3', '', 'say this, not that'),
    ...(p.dont ? [group('slab', ['p', 'label', `${record.name} says, please don’t say`], ['h4', '', p.dont])] : []),
    ...p.say.map(s => group('say', ['p', 'label', 'say'], ['p', '', `“${s.say}”`], ['p', 'label', 'not'], ['p', 'not', `“${s.not}”`])),
    group('slab never', ['p', '', speak('this page is for understanding her, not for winning arguments. if she’s upset, there’s a reason. ask about it.', record.pronouns)]),
    make('h3', '', 'coming up'),
    make('p', 'prose', `${p.coming.title}.`), ...(p.coming.text ? [make('p', 'help', p.coming.text)] : []),
    // nothing about today's hormones while a period is late: nobody knows
    ...(p.late ? [] : [make('h3', '', 'why this happens'), make('p', 'prose', p.why), charts.pair(), ...science(p)]));
}

/** Everything behind today, folded away until it's asked for. */
function science(p) {
  const more = make('div', 'science'), toggle = make('button', 'more'), glance = make('button', 'link', 'the cycle at a glance →');
  glance.addEventListener('click', charts.wheel);
  more.append(
    chapter('what’s happening'), make('p', 'prose', p.happening), make('p', 'prose', p.science),
    chapter('what it can feel like'), make('p', 'prose', p.canFeel), make('p', 'prose', p.inside),
    chapter('hormones', 'where each one is today, and which way it’s heading'), charts.hormones(),
    chapter('the body today', 'tap one to see it across the cycle'), charts.signals(),
    orbs(p), glance);
  const show = open => {
    more.hidden = !open;
    toggle.textContent = open ? 'show less' : 'tell me more';
    toggle.setAttribute('aria-expanded', String(open));
  };
  show(false);
  toggle.addEventListener('click', () => {
    const open = more.hidden, was = toggle.getBoundingClientRect().top;
    show(open);
    // folding up keeps the button under the thumb, instead of jumping down the page
    if (!open) toggle.closest('.sheet').scrollTop += toggle.getBoundingClientRect().top - was;
  });
  // it opens above its own button, so closing it again is at the end of the reading
  return [more, toggle];
}

let painted;
function repaint() {
  if (!record || $('page').hidden) return;
  const page = $('page'), width = page.clientWidth, height = page.scrollHeight;
  const cycle = makeCycle(record), state = paintState(cycle, paintDay(cycle), content);
  document.body.classList.toggle('light-title', state.darkness > .5);
  const hex = n => `#${n.toString(16).padStart(6, '0')}`;
  hero.paint(hex(state.hexes[1]), '#4e7079');

  // a long page at full sharpness is a lot of memory for an older phone
  const scale = Math.min(devicePixelRatio || 1, 2, Math.sqrt(8e6 / (width * height)));
  const wordsEnd = Math.round($('under').getBoundingClientRect().bottom - page.getBoundingClientRect().top);
  const key = JSON.stringify([state, width, height, night.matches, scale, wordsEnd]);
  if (key === painted) return;
  painted = key;
  paint($('painting'), { state, width, height, skyHeight: 430, night: night.matches, scale, wordsEnd });
}

// MARK: groceries

const TICKS = 'tidaily.ticks', THREE_DAYS = 3 * 864e5;
let memory = {};
function ticks() {
  try { memory = JSON.parse(localStorage.getItem(TICKS)) || {}; } catch { /* private window: this visit only */ }
  return Object.fromEntries(Object.entries(memory).filter(([, at]) => Date.now() - at <= THREE_DAYS));
}
function saveTicks(next) {
  memory = next;
  try { localStorage.setItem(TICKS, JSON.stringify(next)); } catch { /* same */ }
}

function showGroceries() {
  const cycle = makeCycle(record), dinner = dinnerList(cycle, shownDay, content);
  put('groceries-lead', `${dinner.length ? 'dinner first, then ' : ''}fresh things to have around for ${record.name} over the next 7 days.`);
  const food = says(record, 'food');
  $('comfort').hidden = !food;
  put('comfort-who', `${record.name} says, bring me`);
  put('comfort-words', food ?? '');
  const ticked = ticks();
  $('clear').hidden = !Object.keys(ticked).length;
  const groups = [...dinner.map(d => ({ aisle: `for ${d.dish}`, items: d.items.map(name => ({ name, why: '', key: `${d.dish}: ${name}` })) })),
    ...weekList(cycle, shownDay, content, dinner)];
  $('aisles').replaceChildren(...groups.flatMap(group => [
    make('h3', 'label aisle', group.aisle),
    ...group.items.map(item => {
      const key = item.key ?? item.name;
      // only the circle and the name tick it, so a brush while scrolling does nothing
      const row = make('div', 'grocery'), button = make('button', 'item');
      button.setAttribute('aria-pressed', String(key in ticked));
      button.setAttribute('aria-label', [item.name, item.why].filter(Boolean).join(', '));
      button.append(tickCircle(item.name), make('b', '', item.name));
      row.append(button, ...(item.why ? [make('p', 'detail', item.why)] : []));
      button.addEventListener('click', () => {
        const now = ticks(), on = !(key in now);
        if (on) now[key] = Date.now(); else delete now[key];
        saveTicks(now);
        button.setAttribute('aria-pressed', String(on));
        $('clear').hidden = !Object.keys(now).length;
      });
      return row;
    })]));
}

// MARK: wiring

const hero = mountHero($('hero'), $('hero-art'), () => { if (record) openSheet('closer'); else hero.back(); });
$('other').addEventListener('click', () => openSheet('closer'));
function openSheet(id) {
  if ($(id).open) return;
  open($(id));
  $(id).querySelector('.sheet').scrollTop = 0;
}
$('closer').addEventListener('close', () => hero.back());
$('detail').addEventListener('click', e => { if (e.target === $('detail')) $('detail').close(); });
for (const id of ['move-list', 'coming-list']) $(id).addEventListener('click', () => openSheet('groceries'));
for (const b of document.querySelectorAll('.close')) b.addEventListener('click', () => b.closest('dialog').close());
$('clear').addEventListener('click', () => { saveTicks({}); showGroceries(); });
$('retry').addEventListener('click', () => { say('one moment…'); refresh(); });

document.addEventListener('visibilitychange', () => { if (!document.hidden) refresh(); });
addEventListener('pageshow', e => { if (e.persisted) refresh(); });
addEventListener('hashchange', refresh);
const repaintAll = () => { repaint(); paintSheets(); };
night.addEventListener('change', repaintAll);
let resizing;
const watcher = new ResizeObserver(() => { clearTimeout(resizing); resizing = setTimeout(repaintAll, 150); });
watcher.observe($('page'));
document.fonts.ready.then(repaintAll);   // the words move a little when their font lands

refresh();
