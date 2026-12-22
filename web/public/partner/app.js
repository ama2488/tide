import { parseLink, open as unscramble, BadRecord } from './crypto.js';
import { makeCycle, today } from './cycle.js';
import { pageFor } from './words.js';
import { weekList } from './groceries.js';
import { paintState } from './paint-state.js';
import { paint } from './painting.js';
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
  ['beThere', 'be there', '#d98f86', '#e9b7a0'], ['cook', 'cook', '#e2ae52', '#c98a6b'],
  ['plan', 'plan', '#8fae98', '#b9c9a0'], ['goodToKnow', 'good to know', '#9a6b88', '#c7a3b8'],
];
const SVG = 'http://www.w3.org/2000/svg';
function svg(tag, attributes) {
  const el = document.createElementNS(SVG, tag);
  for (const [k, v] of Object.entries(attributes)) el.setAttribute(k, v);
  return el;
}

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

// The top of today's painting, borrowed for the page that's opening.
function paintSky(canvas) {
  const from = $('painting'), page = $('page'), ratio = from.width / page.clientWidth;
  canvas.width = from.width;
  canvas.height = Math.round(300 * ratio);
  canvas.getContext('2d').drawImage(from, 0, 0, canvas.width, canvas.height, 0, 0, canvas.width, canvas.height);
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
  put('energy', p.energy.label);
  $('energy-orb').style.opacity = .3 + .65 * p.energy.level;
  put('mood', p.mood);
  put('company', p.company);
  put('footer-name', record.name);

  $('rows').replaceChildren(...ROWS.map(([id, label, deep, pale]) => {
    const row = make('div', 'row'), words = make('div');
    words.append(make('p', 'label', label), make('h3', '', p[id].title), make('p', 'detail', p[id].text));
    row.append(rowArt(id, deep, pale), words);
    return row;
  }));

  put('closer-title', p.momentName);
  $('closer-body').replaceChildren(
    make('p', 'prose', p.happening), make('p', 'prose feel', p.canFeel),
    ...['goodToKnow', 'beThere', 'plan'].flatMap(id => [
      sectionHead(id),
      ...p.all[id].map(i => {
        const entry = make('div', 'entry'), words = make('div');
        words.append(make('h4', '', i.title), make('p', 'detail', i.text));
        entry.append(dot(ROWS.find(r => r[0] === id)[2]), words);
        return entry;
      })]));

  showGroceries();
  repaint();
}

let painted;
function repaint() {
  if (!record || $('page').hidden) return;
  const page = $('page'), width = page.clientWidth, height = page.scrollHeight;
  const cycle = makeCycle(record), state = paintState(cycle, cycle.cycleDay(shownDay), content);
  document.body.classList.toggle('light-title', state.darkness > .5);
  const hex = n => `#${n.toString(16).padStart(6, '0')}`;
  hero.paint(hex(state.hexes[1]), '#7fa3a8');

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

function aisleHead(name, i) {
  const head = make('div', 'aisle');
  head.append(dot(ROWS[i % ROWS.length][2]), make('h3', '', name));
  return head;
}

function showGroceries() {
  put('groceries-lead', `good things to have around for ${record.name} over the next 7 days.`);
  const ticked = ticks();
  $('clear').hidden = !Object.keys(ticked).length;
  $('aisles').replaceChildren(...weekList(makeCycle(record), shownDay, content).flatMap((group, i) => [
    aisleHead(group.aisle, i),
    ...group.items.map(item => {
      const button = make('button', 'item'), words = make('span');
      button.setAttribute('aria-pressed', String(item.name in ticked));
      words.append(make('b', '', item.name), make('small', '', item.why));
      button.append(make('i'), words);
      button.addEventListener('click', () => {
        const now = ticks(), on = !(item.name in now);
        if (on) now[item.name] = Date.now(); else delete now[item.name];
        saveTicks(now);
        button.setAttribute('aria-pressed', String(on));
        $('clear').hidden = !Object.keys(now).length;
      });
      return button;
    })]));
}

// MARK: wiring

const hero = mountHero($('hero'), $('hero-art'), () => { if (record) openSheet('closer'); else hero.back(); });
function openSheet(id) {
  $(id).showModal();
  paintSky($(id).querySelector('.sky'));
  $(id).scrollTop = 0;
}
$('closer').addEventListener('close', () => hero.back());
$('groceries-link').addEventListener('click', () => openSheet('groceries'));
for (const b of document.querySelectorAll('.close')) b.addEventListener('click', () => b.closest('dialog').close());
$('clear').addEventListener('click', () => { saveTicks({}); showGroceries(); });
$('retry').addEventListener('click', () => { say('one moment…'); refresh(); });

document.addEventListener('visibilitychange', () => { if (!document.hidden) refresh(); });
addEventListener('pageshow', e => { if (e.persisted) refresh(); });
addEventListener('hashchange', refresh);
night.addEventListener('change', repaint);
let resizing;
new ResizeObserver(() => { clearTimeout(resizing); resizing = setTimeout(repaint, 150); }).observe($('page'));

refresh();
