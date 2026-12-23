import { parseLink, open as unscramble, BadRecord } from './crypto.js';
import { makeCycle, today } from './cycle.js';
import { pageFor } from './words.js';
import { weekList } from './groceries.js';
import { svg, energyOrb, attentionOrb, hormoneWisp, tickCircle } from './art.js';
import { paintState } from './paint-state.js';
import { PAINT } from './palette.js';
import { paint } from './painting.js';
import { makeCharts } from './charts.js';
import { mountHero } from './hero.js';

const $ = id => document.getElementById(id);
const night = matchMedia('(prefers-color-scheme: dark)');
let content, record, shownDay;

// Every word goes in as plain text, so nothing in a record can become markup.
const put = (id, text) => { $(id).textContent = text; };
function make(tag, className, text) {
  const el = document.createElement(tag);
  if (className) el.className = className;
  if (text !== undefined) el.textContent = text;
  return el;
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
  const mine = ++latest, link = parseLink(location.hash);
  if (!link) { record = null; return say('this link looks incomplete. ask them to send it again.'); }
  try {
    content ??= await fetch('content.json').then(r => { if (!r.ok) throw new Error('content'); return r.json(); });
    for (const [id, moment] of Object.entries(content.moments)) moment.palette = PAINT[id];
    const next = await fetchRecord(link);
    if (mine !== latest) return;
    record = next;
    show();
  } catch (error) {
    if (mine !== latest) return;
    if (error instanceof NotShared) { record = null; say('this page isn’t being shared right now.'); }
    else if (error instanceof BadRecord) { record = null; say('this link can’t open the page. ask them to send it again.'); }
    // no signal: keep what's already on screen, for whichever day it is now
    else if (record) show();
    else say('can’t reach tidaily. check your connection and try again.', true);
  }
}

// MARK: showing the day

const ROWS = [
  ['beThere', 'be there', '#b0623f', '#d0a27c'], ['cook', 'cook', '#c99a45', '#a8704a'],
  ['plan', 'plan', '#7d9a86', '#a9b594'], ['goodToKnow', 'good to know', '#5b7f86', '#93aeb0'],
];
function rowArt(id, deep, pale) {
  const art = svg('svg', { class: 'art', viewBox: '0 0 120 96', 'aria-hidden': 'true' });
  const wash = svg('g', { filter: 'url(#rough)' });
  wash.append(
    svg('ellipse', { cx: 62, cy: 50, rx: 44, ry: 31, fill: deep, opacity: .5 }),
    svg('ellipse', { cx: 50, cy: 44, rx: 30, ry: 23, fill: pale, opacity: .5 }),
    svg('ellipse', { cx: 74, cy: 58, rx: 20, ry: 14, fill: deep, opacity: .45 }));
  art.append(wash, svg('use', { href: `#art-${id}` }));
  return art;
}

function sectionHead(id) {
  const [, label, deep, pale] = ROWS.find(r => r[0] === id), head = make('div', 'section');
  head.append(rowArt(id, deep, pale), make('h3', '', label));
  return head;
}

function dot(color) {
  const el = make('i', 'dot');
  el.style.background = color;
  return el;
}

// A wash of today's sky for the pages that open over this one. It's painted
// once, ahead of time and as tall as the screen, so opening one only has to
// show words.
let washed, wash;
function paintSheets() {
  if (!record || $('page').hidden) return;
  const cycle = makeCycle(record), state = paintState(cycle, cycle.cycleDay(shownDay), content);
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

function show() {
  shownDay = today();
  const p = pageFor(record, shownDay, content);
  $('message').hidden = true;
  $('page').hidden = false;

  put('eyebrow', p.eyebrow);
  put('moment', p.momentName);
  put('period', p.periodLine);
  put('line', p.line);
  $('stale').hidden = !p.stale;
  $('felt').hidden = !p.checkIn;
  if (p.checkIn) {
    put('felt-who', `${record.name} checked in today`);
    put('felt-words', p.checkIn.words);
    put('felt-note', p.checkIn.note);
  }
  put('happening', p.happening);
  put('can-feel', p.canFeel);
  put('footer-name', record.name);

  $('rows').replaceChildren(...ROWS.map(([id, label, deep, pale]) => {
    const row = make('div', 'row'), words = make('div');
    words.append(make('p', 'label', label), make('h3', '', p[id].title), make('p', 'detail', p[id].text));
    row.append(rowArt(id, deep, pale), words);
    return row;
  }));

  showCloser(p);
  $('readings').replaceChildren(...readings(p));
  showGroceries();
  repaintAll();
}

// MARK: look closer. What's going on first, the ideas after.

function chapter(title, note) {
  const head = make('div', 'chapter');
  head.append(make('h3', 'label', title));
  if (note) head.append(make('p', 'note', note));
  return head;
}

function chips(words, color) {
  const el = make('ul', 'chips');
  el.style.setProperty('--tint', color);
  el.append(...words.map(w => make('li', '', w)));
  return el;
}

/** The first few things, today's first, and the rest when asked for. */
function entries(id, items, first, start = 0) {
  const color = ROWS.find(r => r[0] === id)[2], el = make('div', 'entries');
  const all = [...items.slice(start), ...items.slice(0, start)].map(i => {
    const entry = make('div', 'entry'), words = make('div');
    words.append(make('h4', '', i.title), make('p', 'detail', i.text));
    entry.append(dot(color), words);
    return entry;
  });
  el.append(...all);
  if (all.length > first + 1) {
    const toggle = make('button', 'link rest');
    const show = open => {
      for (const entry of all.slice(first)) entry.hidden = !open;
      toggle.textContent = open ? 'show less' : `${all.length - first} more`;
      toggle.setAttribute('aria-expanded', String(open));
    };
    show(false);
    toggle.addEventListener('click', () => {
      const open = toggle.getAttribute('aria-expanded') !== 'true', was = toggle.getBoundingClientRect().top;
      show(open);
      // folding up keeps the button under the thumb, instead of jumping down the page
      if (!open) toggle.closest('.sheet').scrollTop += toggle.getBoundingClientRect().top - was;
    });
    el.append(toggle);
  }
  return el;
}

const WAYS = { more: '↑', usual: '→', less: '↓' };
const FOODS = { protein: 'var(--rust)', carbs: 'var(--ochre)', fats: 'var(--sage)', calories: 'var(--plum)' };
function plate(p) {
  const el = make('div', 'plate'), needs = make('div', 'needs');
  for (const [need, way] of p.plate) {
    // a painted dot that swells for more and shrinks for less
    const one = make('div', `need ${way}`), blot = make('span', 'blot'), paint = make('i'), arrow = make('span', '', WAYS[way]);
    arrow.setAttribute('aria-hidden', 'true');
    paint.style.background = FOODS[need];
    blot.append(paint, arrow);
    one.append(blot, make('span', 'word', need), make('span', 'label', way));
    needs.append(one);
  }
  const nutrients = make('div', 'nutrients');
  nutrients.append(...p.nutrients.map(n => {
    const row = make('div', 'nutrient');
    row.append(chips([n.name], FOODS.protein), make('p', '', n.foods.join(' · ')));
    return row;
  }));
  el.append(make('p', 'label', 'compared to usual'), needs, make('p', 'label', 'what helps most now'), nutrients);
  return el;
}

const EFFORT = ['rest', 'gentle', 'moderate', 'strong', 'all out'];
function movement(p) {
  const v = p.movement.level, el = make('div', 'movement'), steps = make('div', 'steps'), ends = make('div', 'ends label');
  steps.setAttribute('aria-hidden', 'true');
  for (let i = 0; i < 5; i++) {
    const step = make('i', v >= i / 5 + .1 ? 'on' : '');
    step.style.height = `${12 + i * 5}px`;
    if (step.className) step.style.opacity = .45 + .12 * i;
    steps.append(step);
  }
  ends.append(make('span', '', 'rest'), make('span', '', 'all out'));
  const word = EFFORT[v >= .85 ? 4 : v >= .65 ? 3 : v >= .45 ? 2 : v >= .25 ? 1 : 0];
  el.append(make('p', 'label', 'movement that suits today'), make('p', 'effort', word), steps, ends, chips(p.movement.bestFor, 'var(--sage)'));
  return el;
}

const art = {
  energy: p => energyOrb(p.energy.level),
  attention: p => attentionOrb(p.attention.level, accent()),
  hormones: () => { const cycle = makeCycle(record); return hormoneWisp(cycle, content, cycle.cycleDay(shownDay)); },
};
/** The color the app picks out of today's painting. */
function accent() {
  const cycle = makeCycle(record), [, second] = paintState(cycle, cycle.cycleDay(shownDay), content).hexes;
  return `#${second.toString(16).padStart(6, '0')}`;
}

/** Energy and attention, side by side with what's behind them. */
function orbs(p) {
  const el = make('div', 'orbs');
  el.append(...['energy', 'attention'].map(id => {
    const box = make('button');
    box.append(art[id](p), make('span', 'label', `${id} · ${p[id].label}`), make('span', 'detail', p[id].why));
    box.addEventListener('click', () => openReading(id, p));
    return box;
  }));
  return el;
}

function openReading(id, p) {
  if (id === 'hormones') return charts.curves();
  const big = make('div', 'big-orb'), today = [make('p', 'label across', 'today'), make('p', 'about', p[id].why)];
  big.append(art[id](p));
  if (id === 'energy') return charts.energy(big, ...today);
  openDetail(id, big, make('p', 'value', p[id].label), make('p', 'label', 'a wide halo when outward · a dense core when inward'),
    ...today, make('p', 'label across', 'mood and company'), make('p', 'about', `${p.mood}. ${p.company}.`));
}

/** The three readings under today's words. Each opens what's behind it. */
function readings(p) {
  return ['energy', 'attention', 'hormones'].map(id => {
    const button = make('button', 'one');
    button.append(art[id](p), make('span', 'label', id), make('span', 'reading', p[id].label));
    button.addEventListener('click', () => openReading(id, p));
    return button;
  });
}

function openDetail(title, ...parts) {
  put('detail-title', title);
  $('detail-body').replaceChildren(...parts);
  $('detail').showModal();
  $('detail').querySelector('.sheet').scrollTop = 0;
}

let closerFor, charts;
function showCloser(p) {
  // nothing new since last time: keep the day and the lists as they were left
  const key = JSON.stringify([shownDay, record]);
  if (key === closerFor) return;
  closerFor = key;
  const cycle = makeCycle(record);
  charts = makeCharts({ cycle, content, today: cycle.cycleDay(shownDay), say: s => s.replaceAll('{name}', () => record.name), open: openDetail });
  const start = id => Math.max(p.all[id].findIndex(i => i.title === p[id].title), 0);
  const color = `var(--${p.phase})`, glance = make('button', 'link', 'the cycle at a glance →');
  glance.addEventListener('click', charts.wheel);
  put('closer-title', p.momentName);
  put('closer-eyebrow', p.depthEyebrow);
  // the app's own order, then what a partner can do with it
  $('closer-body').replaceChildren(
    chapter('what’s happening'), make('p', 'prose', p.happening), make('p', 'prose', p.science),
    chapter('hormones', 'where each one is today, and which way it’s heading'), charts.hormones(),
    chapter('the body today', 'tap one to see it across the cycle'), charts.signals(),
    orbs(p),
    chapter('what it can feel like'), make('p', 'prose', p.canFeel), make('p', 'prose', p.inside),
    chapter('what they might notice', 'common around this point in the cycle'), chips(p.expect, color),
    sectionHead('goodToKnow'), entries('goodToKnow', p.all.goodToKnow, 4, start('goodToKnow')),
    ...['beThere', 'cook', 'plan'].flatMap(id => [
      sectionHead(id), make('p', 'label', 'why it helps'), make('p', 'prose why', p.why[id]),
      ...(id === 'cook' ? [plate(p)] : id === 'plan' ? [movement(p)] : []),
      make('p', 'label ideas', 'a few ideas'), entries(id, p.all[id], 3, start(id))]),
    chapter(`this phase · ${p.phase}`, 'where today sits in the whole month'), glance,
    make('p', 'note low', `all of this is drawn from typical patterns. ${record.name} may feel different.`));
}

let painted;
function repaint() {
  if (!record || $('page').hidden) return;
  const page = $('page'), width = page.clientWidth, height = page.scrollHeight;
  const cycle = makeCycle(record), state = paintState(cycle, cycle.cycleDay(shownDay), content);
  document.body.classList.toggle('light-title', state.darkness > .5);
  const hex = n => `#${n.toString(16).padStart(6, '0')}`;
  hero.paint(hex(state.hexes[1]), '#4e7079');

  // a long page at full sharpness is a lot of memory for an older phone
  const scale = Math.min(devicePixelRatio || 1, 2, Math.sqrt(8e6 / (width * height)));
  const key = JSON.stringify([state, width, height, night.matches, scale]);
  if (key === painted) return;
  painted = key;
  paint($('painting'), { state, width, height, skyHeight: 430, night: night.matches, scale });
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
  put('groceries-lead', `fresh things to have around for ${record.name} over the next 7 days.`);
  const ticked = ticks();
  $('clear').hidden = !Object.keys(ticked).length;
  $('aisles').replaceChildren(...weekList(makeCycle(record), shownDay, content).flatMap(group => [
    make('h3', 'label aisle', group.aisle),
    ...group.items.map(item => {
      // only the circle and the name tick it, so a brush while scrolling does nothing
      const row = make('div', 'grocery'), button = make('button', 'item');
      button.setAttribute('aria-pressed', String(item.name in ticked));
      button.setAttribute('aria-label', `${item.name}, ${item.why}`);
      button.append(tickCircle(item.name), make('b', '', item.name));
      row.append(button, make('p', 'detail', item.why));
      button.addEventListener('click', () => {
        const now = ticks(), on = !(item.name in now);
        if (on) now[item.name] = Date.now(); else delete now[item.name];
        saveTicks(now);
        button.setAttribute('aria-pressed', String(on));
        $('clear').hidden = !Object.keys(now).length;
      });
      return row;
    })]));
}

// MARK: wiring

const hero = mountHero($('hero'), $('hero-art'), () => { if (record) openSheet('closer'); else hero.back(); });
function openSheet(id) {
  $(id).showModal();
  $(id).querySelector('.sheet').scrollTop = 0;
}
$('closer').addEventListener('close', () => hero.back());
$('detail').addEventListener('click', e => { if (e.target === $('detail')) $('detail').close(); });
$('groceries-link').addEventListener('click', () => openSheet('groceries'));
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

refresh();
