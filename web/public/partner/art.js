// The app's three painted readings: energy as water, attention as a bloom, and
// estrogen and progesterone as two strokes. Drawn as Overview.swift draws them.
import { makeBody } from './body.js';
import { SeededRandom } from './paint-state.js';

const SVG = 'http://www.w3.org/2000/svg';
export function svg(tag, attributes = {}, text) {
  const el = document.createElementNS(SVG, tag);
  for (const [k, v] of Object.entries(attributes)) el.setAttribute(k, v);
  if (text !== undefined) el.textContent = text;
  return el;
}

const D = 84;   // the size the app draws them at
const canvas = () => svg('svg', { viewBox: `0 0 ${D} ${D}`, class: 'orb', 'aria-hidden': 'true' });
const f = n => n.toFixed(2);

/** The app's wobbly circle, cut with a few straight edges instead of a smooth one. */
const SIDES = 11;
function wobbly(radius, seed, wobble, closed = true, middle = D / 2) {
  const rng = new SeededRandom(seed), turn = 2 * Math.PI, r = radius * (1 - wobble);
  const a1 = wobble * (.5 + rng.unit() * .5), p1 = rng.unit() * turn;
  const a2 = wobble * .5 * rng.unit(), p2 = rng.unit() * turn;
  const a3 = wobble * .25 * rng.unit(), p3 = rng.unit() * turn;
  const start = rng.unit() * turn, total = turn + (closed ? 0 : .12);
  return Array.from({ length: SIDES + 1 }, (_, i) => {
    const t = i / SIDES, a = start + t * total, drift = closed ? 0 : (t - .5) * wobble * .6;
    const k = r * (1 + a1 * Math.sin(2 * a + p1) + a2 * Math.sin(3 * a + p2) + a3 * Math.sin(5 * a + p3) + drift);
    return `${i ? 'L' : 'M'}${f(middle + Math.cos(a) * k)} ${f(middle + Math.sin(a) * k)}`;
  }).join('') + (closed ? 'Z' : '');
}

let made = 0;
/** Energy as a pool of water, gently moving. */
export function energyOrb(level) {
  const el = canvas(), id = `pool-${++made}`, clip = svg('clipPath', { id }), edge = wobbly(D / 2, 12, .06);
  const top = D * .95 - level * D * .9, wave = D / 1.3;   // one wave past the edge, so it can drift and loop
  const water = Array.from({ length: 61 }, (_, i) => {
    const x = i / 60 * (D + wave);
    return `${i ? 'L' : 'M'}${f(x)} ${f(top + 3 * Math.sin(x / wave * 2 * Math.PI))}`;
  }).join('');
  clip.append(svg('path', { d: edge }));
  const pool = svg('g', { 'clip-path': `url(#${id})` });
  pool.append(svg('path', { d: `${water}V${D}H0Z`, class: 'water', fill: 'var(--water)', opacity: .72 }));
  el.append(clip, svg('path', { d: edge, fill: 'var(--water)', opacity: .16 }), pool,
    svg('path', { d: wobbly(D / 2, 13, .06, false), fill: 'none', stroke: 'var(--water)', 'stroke-width': .8, opacity: .6 }));
  return el;
}

/** Attention as a bloom: a wide halo when outward, a dense core when inward. */
export function attentionOrb(value, color) {
  const el = canvas();
  el.append(
    svg('path', { d: wobbly(D / 2 * (.62 + .38 * (1 - value)), 4, .12), fill: color, opacity: .22 + .2 * (1 - value) }),
    svg('path', { d: wobbly(D / 2 * (.16 + .42 * value), 5, .14), fill: color, opacity: .85 }));
  return el;
}

/** Estrogen in gold and progesterone in plum, with a fine line at today. */
export function hormoneWisp(cycle, content, day) {
  const el = canvas(), body = makeBody(cycle, content), left = 2, right = D - 2, top = D * .12, bottom = D * .88;
  for (const h of ['estrogen', 'progesterone']) {
    const d = Array.from({ length: 61 }, (_, i) =>
      `${i ? 'L' : 'M'}${f(left + i / 60 * (right - left))} ${f(bottom - body.at(h, i / 60) * (bottom - top))}`).join('');
    el.append(svg('path', { d, fill: 'none', stroke: `var(--${h})`, 'stroke-width': 2.4, 'stroke-linecap': 'round', 'stroke-linejoin': 'round' }));
  }
  const x = f(left + (Math.min(day, body.length) - .5) / body.length * (right - left));
  el.append(svg('path', { d: `M${x} ${f(top - 4)}V${f(bottom + 4)}`, stroke: 'var(--ink)', 'stroke-width': .6, opacity: .45 }));
  return el;
}

/** The hand-drawn circle beside a grocery, and the tick that goes in it. */
export function tickCircle(name) {
  const el = svg('svg', { viewBox: '0 0 22 22', class: 'tick', 'aria-hidden': 'true' }), rng = new SeededRandom(3);
  const at = (x, y) => [x, y].map(v => f(5 + (v + (rng.unit() - .5) * .06) * 12)).join(' ');
  el.append(
    svg('path', { d: wobbly(11, name.length + 5, .035, false, 11), class: 'ring' }),
    svg('path', { d: `M${at(.08, .55)}Q${at(.24, .66)} ${at(.4, .86)}Q${at(.58, .42)} ${at(.94, .14)}`, class: 'check' }));
  return el;
}
