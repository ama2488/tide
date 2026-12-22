// The app's cycle wheel, hormone curves and painted meters. Touch any day on
// the wheel or a curve and everything here moves to that day.
import { makeBody, HORMONES } from './body.js';
import { SeededRandom } from './paint-state.js';

const PHASES = [['menstrual', 'period', 3], ['follicular', 'follicular', 17], ['ovulatory', 'ovulation', 29], ['luteal', 'luteal', 41]];
const NAMES = { lh: 'LH', fsh: 'FSH', temperature: 'body temp' };
const nameOf = id => NAMES[id] ?? id;
const hormoneInk = h => `var(--${h})`;
// in reading order: how they are, then what the body is doing
const GRID = [['energy', 'ochre'], ['mood', 'ochre'], ['focus', 'ochre'], ['sleep', 'teal'], ['strength', 'sage'],
  ['recovery', 'sage'], ['digestion', 'teal'], ['temperature', 'clay'], ['metabolism', 'clay']];
const W = 334;

const SVG = 'http://www.w3.org/2000/svg';
function svg(tag, attributes = {}, text) {
  const el = document.createElementNS(SVG, tag);
  for (const [k, v] of Object.entries(attributes)) el.setAttribute(k, v);
  if (text !== undefined) el.textContent = text;
  return el;
}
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
 * Builds the three pictures. `name(day)` is what the day is called.
 * Returns the wheel, the hormones and the body, all showing the same day.
 */
export function makeCharts({ cycle, content, today, say }) {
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
    const mark = svg('circle', { r: 10, fill: 'var(--ink)', stroke: 'var(--paper)', 'stroke-width': 2.5 });
    const big = svg('text', { x: C, y: C + 22, class: 'big' });
    art.append(home, mark, svg('text', { x: C, y: C - 36, class: 'small' }, 'day'), big,
      svg('text', { x: C, y: C + 48, class: 'small' }, `of ${cycle.cycle}`));
    art.addEventListener('click', e => {
      const box = art.getBoundingClientRect();
      const x = (e.clientX - box.left) / box.width * 300 - C, y = (e.clientY - box.top) / box.height * 300 - C;
      if (Math.hypot(x, y) < 70) return;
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
      art.setAttribute('aria-label', `day ${d} of ${cycle.cycle}, ${nameDay(d)}`);
    });
    el.append(art, caption(), keys);
    return el;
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
    const el = make('div'), p = plot(208, 'hormones across the cycle, by day'), rows = make('div', 'hormones');
    const parts = HORMONES.map(h => {
      const quiet = h === 'lh' || h === 'fsh';
      const points = Array.from({ length: 121 }, (_, i) => [p.x(i / 120), p.y(body.at(h, i / 120))]);
      const curve = svg('path', { d: line(points), fill: 'none', stroke: hormoneInk(h), 'stroke-width': quiet ? 1.3 : 2.2,
        'stroke-linecap': 'round', 'stroke-linejoin': 'round', ...(quiet && { 'stroke-dasharray': h === 'lh' ? '5 4' : '1.5 3.5' }) });
      p.curves.append(curve);
      const mark = p.spot(hormoneInk(h));

      const row = make('button', 'hormone'), role = make('p', 'detail role', say(content.hormones[h]));
      const bar = meter(0, hormoneInk(h)), arrow = make('span', 'arrow'), word = make('span', 'label');
      arrow.setAttribute('aria-hidden', 'true');
      const unseen = make('span', 'unseen');
      row.append(make('span', 'name', nameOf(h)), bar, arrow, word, unseen);
      role.hidden = true;
      onDay(d => {
        const [sign, way] = body.trend(h, d);
        bar.set(body.level(h, d));
        mark.to(d, body.level(h, d));
        arrow.textContent = sign;
        word.textContent = body.hormoneWord(h, d);
        unseen.textContent = `, ${way}`;
      });
      rows.append(row, role);
      return { h, curve, mark, row, role };
    });
    let alone = null;
    const pick = h => {
      alone = alone === h ? null : h;
      for (const part of parts) {
        const mine = part.h === alone;
        part.curve.setAttribute('opacity', !alone || mine ? 1 : .16);
        part.mark.el.setAttribute('opacity', !alone || mine ? 1 : 0);
        part.row.setAttribute('aria-expanded', String(mine));
        part.role.hidden = !mine;
      }
    };
    for (const part of parts) { part.row.setAttribute('aria-expanded', 'false'); part.row.addEventListener('click', () => pick(part.h)); }
    el.append(caption(), p.art, axis(), rows);
    return el;
  }

  // MARK: the body

  function signals() {
    const el = make('div'), grid = make('div', 'signals'), below = make('div', 'signal-now');
    const p = plot(150, 'one signal across the cycle, by day');
    const name = make('h4'), about = make('p', 'detail');
    const mark = p.spot('var(--ink)'), wash = svg('path', { opacity: .28 }), curve = svg('path', { fill: 'none', stroke: 'var(--ink)', 'stroke-width': 1.5, opacity: .75, 'stroke-linejoin': 'round' });
    p.curves.append(wash, curve);
    let picked;
    const place = d => mark.to(d, body.value(picked, d));
    const title = d => { name.textContent = `${nameOf(picked)} · ${body.word(picked, d)}`; };
    const buttons = GRID.map(([s, tint]) => {
      const button = make('button', 'signal'), bar = meter(0, `var(--${tint})`), word = make('span', 'word');
      button.append(make('span', 'label', nameOf(s)), bar, word);
      onDay(d => { bar.set(body.value(s, d)); word.textContent = body.word(s, d); });
      button.addEventListener('click', () => pick(s));
      grid.append(button);
      return [s, tint, button];
    });
    function pick(s) {
      picked = s;
      const points = Array.from({ length }, (_, i) => [p.x((i + .5) / length), p.y(body.value(s, i + 1))]);
      const [, tint] = GRID.find(g => g[0] === s);
      curve.setAttribute('d', line(points));
      wash.setAttribute('d', `${line(points)}L${f(points.at(-1)[0])} ${p.bottom}L${f(points[0][0])} ${p.bottom}Z`);
      wash.setAttribute('fill', `var(--${tint})`);
      about.textContent = say(content.signals[s]);
      p.art.setAttribute('aria-label', `${nameOf(s)} across the cycle, by day`);
      for (const [id, , button] of buttons) button.setAttribute('aria-pressed', String(id === s));
      place(shown); title(shown);
    }
    pick('energy');
    onDay(d => { place(d); title(d); });
    below.append(name, p.art, axis(), about);
    el.append(caption(), grid, below);
    return el;
  }

  return { wheel, hormones, signals };
}
