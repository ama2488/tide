// The day's sky, cut into ridges and facets: the same colors and moon as the
// day's watercolor, with straight edges. Words sit on the wide, quiet planes below.
import { SeededRandom } from './paint-state.js';
const rgb = hex => [(hex >> 16) & 255, (hex >> 8) & 255, hex & 255];
const mix = (a, b, t) => a.map((c, i) => c + (b[i] - c) * t);
const css = (c, a = 1) => `rgba(${c.map(Math.round).join(',')},${a})`;
const DAY = rgb(0xE9E5DA), NIGHT = rgb(0x101415), PIG = rgb(0x16282E), SEA = rgb(0x4E7079), MOON = [252, 247, 238], TAU = 2 * Math.PI;
export function paint(canvas, { state, width: w, height: h, skyHeight, night, scale, sheet = false, wordsEnd = 0 }) {
  canvas.width = Math.round(w * scale); canvas.height = Math.round(h * scale);
  const ctx = canvas.getContext('2d'); ctx.scale(canvas.width / w, canvas.height / h);
  const rng = new SeededRandom(Math.max(state.seed, 0) * 7919 + 13), u = () => rng.unit();
  const paper = night ? NIGHT : DAY, deep = !night && state.darkness > .5;
  const p = state.hexes.map(rgb).map(c => night ? mix(mix(c, PIG, .45), NIGHT, .22) : c);
  const poly = (pts, fill) => { ctx.fillStyle = fill; ctx.beginPath(); pts.forEach(([x, y], i) => i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)); ctx.closePath(); ctx.fill(); };
  const line = (y, rise, n) => { const up = u() < .5 ? 0 : 1; return Array.from({ length: n + 1 }, (_, i) => [i === 0 ? -4 : i === n ? w + 4 : w * (i + (u() - .5) * .55) / n, y + ((i + up) % 2 ? -1 : 1) * rise * (.35 + u() * .65)]); };
  // one ridge: a flat of color with its shaded faces, laid twice like two passes of a wide brush
  const ridge = (y, rise, color, n, floor, face = .1) => {
    const top = line(y, rise, n), ghost = top.map(([x, yy], i) => [x + (i % 2 ? 7 : -7), yy - 5 - u() * 7]);
    poly([...ghost, [w + 4, floor], [-4, floor]], css(color, .45));
    poly([...top, [w + 4, floor], [-4, floor]], css(color));
    for (let i = 1; i < top.length - 1; i++) {
      const [x, yy] = top[i], next = top[i + 1], prev = top[i - 1];
      if (yy < next[1] && yy < prev[1]) {
        const foot = Math.min(floor, yy + rise * (2 + u() * 1.4));
        poly([[x, yy], next, [x + (next[0] - x) * .35, foot]], css(night ? [0, 0, 0] : mix(color, [30, 36, 40], .8), face * (night ? 1.7 : 1)));
        poly([[x, yy], prev, [x - (x - prev[0]) * .4, foot]], css([255, 250, 238], face * (night ? .28 : .75)));
      }
    }
  };
  const dots = (n, bottom) => { for (let i = 0; i < n; i++) { ctx.fillStyle = css(MOON, .35 + u() * .55); const x = u() * w, y = u() ** 1.3 * bottom, r = .7 + u() * 1.1; poly([[x, y - r], [x + r, y], [x, y + r], [x - r, y]], ctx.fillStyle); } };
  ctx.fillStyle = css(paper); ctx.fillRect(0, 0, w, h);
  const soft = deep || night ? 0 : .12, c = (i, t = soft) => mix(p[i], paper, t);
  if (sheet) {
    // by day the words here are always dark, so a dark sky is let down to meet them
    const lift = !night && state.darkness > .5 ? .2 : 0;
    ctx.fillStyle = css(mix(p[0], paper, .35 + lift)); ctx.fillRect(0, 0, w, 300);
    if (night) dots(24, 110);
    ridge(62, 24, mix(p[1], paper, .42 + lift), 5, 300, .07); ridge(132, 22, mix(p[2], paper, .52 + lift), 6, 300, .06); ridge(196, 20, mix(p[3], paper, .6), 5, 320, .05); ridge(252, 16, paper, 6, 330, 0);
    ctx.fillStyle = css(paper); ctx.fillRect(0, 285, w, h);
  } else {
    const phase = state.moonPhase, R = 42, high = skyHeight * .97 - 45 * Math.sin(Math.PI * phase);
    // the moon always hangs below the words; if they run long, the water makes room
    const my = Math.max(high - 78, wordsEnd + 18 + R), hz = Math.max(high, my + 32);
    canvas.dataset.moonTop = Math.round(my - R);
    ctx.fillStyle = css(c(0)); ctx.fillRect(0, 0, w, h);
    if (night || deep) dots(night ? 34 : 16, hz * .5);
    ridge(100, 40, c(1), 4, h); ridge(hz * .52, 34, c(2), 5, h);
    const lit = .5 - .5 * Math.cos(TAU * phase), mx = w * (.26 + .48 * phase), N = 14;
    const ring = r => Array.from({ length: N }, (_, i) => [mx + Math.cos(i / N * TAU + .2) * r, my + Math.sin(i / N * TAU + .2) * r]);
    poly(ring(R * 2.1), css(MOON, .05 + .07 * lit)); poly(ring(R * 1.5), css(MOON, .06 + .08 * lit)); poly(ring(R), css(MOON));
    const wax = phase < .5, s = wax ? 1 : -1, k = wax ? Math.cos(TAU * phase) : -Math.cos(TAU * (phase - .5)), sh = [];
    for (let i = 0; i <= 7; i++) { const a = -Math.PI / 2 + Math.PI * i / 7; sh.push([mx - s * R * Math.cos(a) * 1.01, my + R * Math.sin(a) * 1.01]); }
    for (let i = 7; i >= 0; i--) { const a = -Math.PI / 2 + Math.PI * i / 7; sh.push([mx + s * R * Math.cos(a) * k, my + R * Math.sin(a)]); }
    poly(sh, css(night ? mix(NIGHT, p[0], .5) : mix(p[1], p[0], .5), night ? .92 : .72));
    ridge(hz - 6, 15, mix(p[3], SEA, night ? .3 : .16), 5, h, .07);
    for (let j = 0; j < 3; j++) { const y = hz + 22 + j * 17, half = 62 - j * 14; poly([[mx - half, y], [mx - half * .1, y - 4], [mx + half, y + 1], [mx + half * .15, y + 5]], css(MOON, (night ? .45 : .6) - j * .13)); }
    // the water: wide, quiet planes, so words sit on something calm
    const order = [2, 0, 3, 1, 0, 3], n = Math.ceil((h - hz) / 210) + 1;
    for (let i = 0; i < n; i++) ridge(hz + 84 + i * 210, 17, mix(mix(p[order[i % 6]], SEA, .25), paper, night ? .5 : .62), 4 + i % 2, h, .035);
  }
  ctx.fillStyle = ctx.createPattern(grain(), 'repeat'); ctx.fillRect(0, 0, w, h);
}
let tile;
function grain() {
  if (tile) return tile; tile = document.createElement('canvas'); tile.width = tile.height = 128;
  const ctx = tile.getContext('2d'), im = ctx.createImageData(128, 128), r = new SeededRandom(42);
  for (let i = 0; i < 16384; i++) { const d = r.unit() < .5; im.data[i * 4 + 3] = Math.trunc(r.unit() * (d ? 16 : 14)); if (!d) im.data.fill(255, i * 4, i * 4 + 3); }
  ctx.putImageData(im, 0, 0); return tile;
}
