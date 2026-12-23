// The app's cycle wheel, painted meters, and the curves that open when you tap
// one. Touch any day on the wheel or a curve to see that day.
import { makeBody, HORMONES } from './body.js';
import { svg } from './art.js';
import { SeededRandom } from './paint-state.js';

const PHASES = [['menstrual', 'period', 3], ['follicular', 'follicular', 17], ['ovulatory', 'ovulation', 29], ['luteal', 'luteal', 41]];
const NAMES = { lh: 'LH', fsh: 'FSH', temperature: 'body temp' };
const nameOf = id => NAMES[id] ?? id;
// in reading order: how they are, then what the body is doing
const GRID = [['mood', 'ochre'], ['focus', 'ochre'], ['libido', 'rose'], ['sleep', 'teal'], ['strength', 'sage'],
  ['recovery', 'sage'], ['digestion', 'teal'], ['temperature', 'clay'], ['metabolism', 'clay']];
const W = 334;

function make(tag, className, text) {
  const el = document.createElement(tag);
  if (className) el.className = className;
  if (text !== undefined) el.textContent = text;
  return el;
}
const f = n => n.toFixed(1);
const line = points => points.map(([x, y], i) => `${i ? 'L' : 'M'}${f(x)} ${f(y)}`).join('');

/** A painted bar: how much, 0 to 1. */
export function meter(value, color) {
  const bar = make('span', 'meter'), fill = make('i');
  bar.setAttribute('aria-hidden', 'true');
  fill.style.background = color;
  bar.append(fill);
  bar.set = v => { fill.style.width = `${Math.round(Math.min(Math.max(v, .06), 1) * 100)}%`; };
  bar.set(value);
  return bar;
}

/**
 * The meters show today. `open(title, ...parts)` shows the closer view behind
 * one, which starts on today and can move to any day.
 */
export function makeCharts({ cycle, content, today, say, open }) {
  const body = makeBody(cycle, content), length = body.length;
  const inCycle = Math.min(today, length);
  const listeners = [];
  let shown = today;
  const nameDay = d => content.moments[cycle.moment(d)].name;

  function go(day) {
    const next = Math.min(Math.max(Math.round(day), 1), length);
    // a day past the usual length has no place of its own on the pictures
    shown = next === inCycle ? today : next;
    for (const update of listeners) update(shown);
  }
  const onDay = update => { listeners.push(update); update(shown); };

  /** Builds a closer view, letting go of the last one. */
  function detail(title, build) {
    listeners.length = 0;
    shown = today;
    open(title, ...build());
  }

  /** Says which day is showing, with the way back once it isn't today. */
  function caption() {
    const el = make('div', 'when'), words = make('p', 'label'), back = make('button', 'link', 'back to today');
    back.addEventListener('click', () => { go(inCycle); });
    el.append(words, back);
    onDay(d => {
      words.textContent = `${d === today ? 'today · ' : ''}day ${d} · ${nameDay(d)}`;
      back.classList.toggle('gone', d === today);
      back.disabled = d === today;
    });
    return el;
  }

  // MARK: the wheel

  function wheel() {
    const el = make('div', 'wheel'), C = 150, R = 122;
    const art = svg('svg', { viewBox: '0 0 300 300', role: 'img' });
    const at = (turn, r) => { const a = (turn - .25) * 2 * Math.PI; return [C + Math.cos(a) * r, C + Math.sin(a) * r]; };
    for (const [phase, , seed] of PHASES) {
      const days = [];
      for (let d = 1; d <= length; d++) if (cycle.phase(d) === phase) days.push(d);
      if (!days.length) continue;
      const from = (days[0] - 1) / length + .018, to = Math.max(days.at(-1) / length - .018, from + .004);
      // three loose passes of the same color, like a brush going over it again
      for (let pass = 0; pass < 3; pass++) {
        const rng = new SeededRandom(seed + pass), a = rng.unit() * 6, b = rng.unit() * 6, steps = 40;
        const points = Array.from({ length: steps + 1 }, (_, i) => {
          const t = from + (to - from) * i / steps;
          return at(t, R + (Math.sin(t * 31 + a) + Math.sin(t * 53 + b)) * 1.5);
        });
        art.append(svg('path', { d: line(points), fill: 'none', stroke: `var(--${phase})`, 'stroke-width': [17, 12, 7][pass],
          'stroke-linecap': 'round', 'stroke-linejoin': 'round', opacity: [.4, .45, .4][pass] }));
      }
    }
    for (let d = 1; d <= length; d++) {
      const [x, y] = at((d - .5) / length, R - 22);
      art.append(svg('circle', { cx: f(x), cy: f(y), r: 1.3, fill: 'var(--soft)', opacity: .7 }));
    }
    const home = svg('circle', { r: 5, fill: 'none', stroke: 'var(--ink)', 'stroke-width': 1.5 });
    const [hx, hy] = at((inCycle - .5) / length, R);
    home.setAttribute('cx', f(hx)); home.setAttribute('cy', f(hy));
    const [tx, ty] = at((inCycle - .5) / length, R - 46), here = svg('text', { x: f(tx), y: f(ty + 4), class: 'here' }, 'today');
    const mark = svg('circle', { r: 10, fill: 'var(--ink)', stroke: 'var(--paper)', 'stroke-width': 2.5 });
    const big = svg('text', { x: C, y: C + 22, class: 'big' });
    art.append(home, here, mark, svg('text', { x: C, y: C - 36, class: 'small' }, 'day'), big,
      svg('text', { x: C, y: C + 48, class: 'small' }, `of ${cycle.cycle}`));
    art.addEventListener('click', e => {
      const box = art.getBoundingClientRect();
      const x = (e.clientX - box.left) / box.width * 300 - C, y = (e.clientY - box.top) / box.height * 300 - C;
      if (Math.hypot(x, y) < 88) return;   // the middle isn't a day
      const turn = (Math.atan2(y, x) / (2 * Math.PI) + 1.25) % 1;
      go(Math.floor(turn * length) + 1);
    });
    const keys = make('div', 'phases');
    for (const [phase, label] of PHASES) {
      const days = [];
      for (let d = 1; d <= length; d++) if (cycle.phase(d) === phase) days.push(d);
      if (!days.length) continue;
      const key = make('button', 'phase', label), spot = make('i', 'dot');
      spot.style.background = `var(--${phase})`;
      key.prepend(spot);
      key.addEventListener('click', () => go(days[Math.floor((days.length - 1) / 2)]));
      onDay(d => key.setAttribute('aria-pressed', String(cycle.phase(d) === phase)));
      keys.append(key);
    }
    onDay(d => {
      const [x, y] = at((Math.min(d, length) - .5) / length, R);
      mark.setAttribute('cx', f(x)); mark.setAttribute('cy', f(y));
      big.textContent = d;
      here.setAttribute('opacity', d === today ? 0 : 1);
      art.setAttribute('aria-label', `day ${d} of ${cycle.cycle}, ${nameDay(d)}`);
    });
    const feel = make('p', 'about');
    onDay(d => { feel.textContent = say(content.moments[cycle.moment(d)].canFeel); });
    el.append(art, caption(), keys);
    return [el, make('p', 'label across', 'how it can feel'), feel];
  }

  // MARK: curves

  /** A picture of the whole cycle, left to right, that follows a finger. */
  function plot(height, label) {
    const top = 14, bottom = height - 16, x = t => 4 + t * (W - 8), y = v => bottom - v * (bottom - top);
    const art = svg('svg', { viewBox: `0 0 ${W} ${height}`, class: 'plot', role: 'slider', tabindex: 0,
      'aria-label': label, 'aria-valuemin': 1, 'aria-valuemax': length });
    for (const share of [0, .5, 1]) {
      art.append(svg('path', { d: `M4 ${f(y(share))}H${W - 4}`, stroke: 'var(--soft)', 'stroke-width': 1, opacity: .16 }));
    }
    for (let d = 1; d <= length; d++) {
      art.append(svg('rect', { x: f(x((d - 1) / length)), y: bottom + 8, width: f((W - 8) / length + .4), height: 4,
        fill: `var(--${cycle.phase(d)})`, opacity: .75 }));
    }
    const curves = svg('g'), post = svg('path', { stroke: 'var(--ink)', 'stroke-width': 1, 'stroke-dasharray': '2 3', opacity: .6 });
    const marks = svg('g');
    art.append(curves, post, marks);

    const reach = e => {
      const box = art.getBoundingClientRect();
      go(Math.floor(((e.clientX - box.left) / box.width * W - 4) / (W - 8) * length) + 1);
    };
    let held = false;
    art.addEventListener('pointerdown', e => { held = true; art.setPointerCapture(e.pointerId); reach(e); });
    art.addEventListener('pointermove', e => { if (held) reach(e); });
    for (const end of ['pointerup', 'pointercancel']) art.addEventListener(end, () => { held = false; });
    art.addEventListener('keydown', e => {
      const to = { ArrowRight: shown + 1, ArrowUp: shown + 1, ArrowLeft: Math.min(shown, length) - 1,
        ArrowDown: Math.min(shown, length) - 1, Home: 1, End: length }[e.key];
      if (to !== undefined) { e.preventDefault(); go(to); }
    });
    onDay(d => {
      const t = (Math.min(d, length) - .5) / length;
      post.setAttribute('d', `M${f(x(t))} ${top - 6}V${bottom + 5}`);
      art.setAttribute('aria-valuenow', Math.min(d, length));
      art.setAttribute('aria-valuetext', `day ${d}, ${nameDay(d)}`);
    });
    const spot = color => {
      const c = svg('circle', { r: 4.5, fill: color, stroke: 'var(--paper)', 'stroke-width': 2 });
      marks.append(c);
      return { el: c, to: (d, v) => { c.setAttribute('cx', f(x((Math.min(d, length) - .5) / length))); c.setAttribute('cy', f(y(v))); } };
    };
    return { art, curves, x, y, bottom, spot };
  }

  function axis() {
    const el = make('div', 'axis label'), mid = make('span', '', `ovulation ~ day ${cycle.ovulationDay}`);
    const at = (cycle.ovulationDay - .5) / length;
    mid.style.left = `${Math.min(Math.max(at, .38), .62) * 100}%`;
    el.append(make('span', '', 'day 1'), mid, make('span', '', `day ${length}`));
    return el;
  }

  // MARK: hormones

  function hormones() {
    const rows = make('div', 'hormones');
    rows.append(...HORMONES.map(h => {
      const row = make('button', 'hormone'), bar = meter(0, `var(--${h})`), arrow = make('span', 'arrow');
      const word = make('span', 'label'), unseen = make('span', 'unseen');
      arrow.setAttribute('aria-hidden', 'true');
      row.append(make('span', 'name', nameOf(h)), bar, arrow, word, unseen);
      const [sign, way] = body.trend(h, today);
      bar.set(body.level(h, today));
      arrow.textContent = sign;
      word.textContent = body.hormoneWord(h, today);
      unseen.textContent = `, ${way}`;
      row.addEventListener('click', () => detail('hormones', () => curves(h)));
      return row;
    }));
    return rows;
  }

  /** All five across the cycle, with the one that was tapped, if any, standing out. */
  function curves(first) {
    const p = plot(210, 'hormones across the cycle, by day'), roles = make('div', 'roles');
    const parts = HORMONES.map(h => {
      const points = Array.from({ length: 121 }, (_, i) => [p.x(i / 120), p.y(body.at(h, i / 120))]);
      const curve = svg('path', { d: line(points), fill: 'none', stroke: `var(--${h})`, 'stroke-width': 2.2,
        'stroke-linecap': 'round', 'stroke-linejoin': 'round' });
      const mark = p.spot(`var(--${h})`), row = make('button', 'role'), spot = make('i', 'dot'), now = make('span', 'label');
      spot.style.background = `var(--${h})`;
      row.append(spot, make('b', '', nameOf(h)), now, make('span', 'detail', say(content.hormones[h])));
      onDay(d => {
        mark.to(d, body.level(h, d));
        now.textContent = `${body.hormoneWord(h, d)} · ${body.trend(h, d)[1]}`;
      });
      p.curves.append(curve);
      roles.append(row);
      return { h, curve, mark, row };
    });
    let alone = null;
    const pick = h => {
      alone = alone === h ? null : h;
      for (const part of parts) {
        const mine = part.h === alone;
        part.curve.setAttribute('opacity', !alone || mine ? 1 : .22);
        part.curve.setAttribute('stroke-width', mine ? 3 : 2.2);
        part.mark.el.setAttribute('opacity', !alone || mine ? 1 : 0);
        part.row.setAttribute('aria-pressed', String(mine));
      }
      const top = parts.find(part => part.h === alone);
      if (top) top.curve.parentNode.append(top.curve);
    };
    for (const part of parts) part.row.addEventListener('click', () => pick(part.h));
    pick(first);
    return [caption(), p.art, axis(), roles];
  }

  /** Only the two that shape the month, with their names on them. Tap for all five. */
  function pair() {
    const H = 170, top = 26, bottom = H - 26, x = t => 4 + t * (W - 8), y = v => bottom - v * (bottom - top - 8);
    const art = svg('svg', { viewBox: `0 0 ${W} ${H}`, 'aria-hidden': 'true' }), button = make('button', 'pair');
    const peak = h => { let best = 0; for (let i = 0; i <= 120; i++) if (body.at(h, i / 120) > body.at(h, best)) best = i / 120; return x(best); };
    const now = x((inCycle - .5) / length);
    art.append(svg('path', { d: `M4 ${bottom + 6}H${W - 4}`, stroke: 'var(--soft)', 'stroke-width': 1, opacity: .35 }),
      svg('path', { d: `M${f(now)} ${top}V${bottom + 6}`, stroke: 'var(--ink)', 'stroke-width': 1, 'stroke-dasharray': '2 3', opacity: .6 }));
    for (const h of ['estrogen', 'progesterone']) {
      const points = Array.from({ length: 121 }, (_, i) => [x(i / 120), y(body.at(h, i / 120))]);
      art.append(svg('path', { d: line(points), fill: 'none', stroke: `var(--${h})`, 'stroke-width': 2.4, 'stroke-linecap': 'round', 'stroke-linejoin': 'round' }),
        svg('circle', { cx: f(now), cy: f(y(body.level(h, today))), r: 4.5, fill: `var(--${h})`, stroke: 'var(--paper)', 'stroke-width': 2 }));
    }
    // side by side above the lines, however close the two peaks are
    const e = Math.max(peak('estrogen') + 14, 70), p = Math.min(Math.max(peak('progesterone') - 44, e + 12), W - 100);
    art.append(svg('text', { x: f(e), y: 14, 'text-anchor': 'end' }, 'estrogen'), svg('text', { x: f(p), y: 14 }, 'progesterone'),
      svg('text', { x: f(Math.min(Math.max(now, 22), W - 22)), y: H - 4, 'text-anchor': 'middle' }, 'today'));
    if (now > 90) art.append(svg('text', { x: 4, y: H - 4 }, 'period'));
    button.setAttribute('aria-label', 'estrogen and progesterone across the cycle. see all five hormones');
    button.append(art);
    button.addEventListener('click', () => detail('hormones', () => curves(null)));
    return button;
  }

  // MARK: the body

  function signals() {
    const grid = make('div', 'signals');
    grid.append(...GRID.map(([s, tint]) => {
      const button = make('button', 'signal'), bar = meter(0, `var(--${tint})`), word = make('span', 'word', body.word(s, today));
      button.append(make('span', 'label', nameOf(s)), bar, word);
      bar.set(body.value(s, today));
      button.addEventListener('click', () => detail(nameOf(s), () => signal(s, tint)));
      return button;
    }));
    return grid;
  }

  /** One signal across the whole cycle. */
  function signal(s, tint) {
    const p = plot(170, `${nameOf(s)} across the cycle, by day`), word = make('p', 'now');
    const points = Array.from({ length }, (_, i) => [p.x((i + .5) / length), p.y(body.value(s, i + 1))]);
    p.curves.append(
      svg('path', { d: `${line(points)}L${f(points.at(-1)[0])} ${p.bottom}L${f(points[0][0])} ${p.bottom}Z`, fill: `var(--${tint})`, opacity: .4 }),
      svg('path', { d: line(points), fill: 'none', stroke: 'var(--ink)', 'stroke-width': 1.5, opacity: .75, 'stroke-linejoin': 'round' }));
    const mark = p.spot('var(--ink)');
    onDay(d => { word.textContent = body.word(s, d); mark.to(d, body.value(s, d)); });
    return [word, caption(), p.art, axis(), make('p', 'label across', 'across the cycle'), make('p', 'about', say(content.signals[s]))];
  }

  /** Energy's own page: the art it's given, its curve, then anything else. */
  const energy = (art, ...after) => detail('energy', () => [art, ...signal('energy', 'water'), ...after]);

  return { hormones, pair, signals, energy, curves: () => detail('hormones', () => curves(null)), wheel: () => detail('the cycle at a glance', wheel) };
}
