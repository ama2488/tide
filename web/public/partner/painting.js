// The day's watercolor, stroke for stroke as the app paints it
// (WatercolorPainter in WatercolorPage.swift), on cooler paper over a deeper
// sea. Skies that carry a light title are laid on thicker, so it's easy to read.
import { SeededRandom } from './paint-state.js';

const rgb = hex => [(hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF];
const mix = (a, b, t) => a.map((c, i) => c + (b[i] - c) * t);
const css = (c, alpha) => `rgba(${c.map(Math.round).join(',')},${alpha})`;

const DAY = rgb(0xE9E5DA), NIGHT = rgb(0x101415), NIGHT_PIGMENT = rgb(0x16282E);
const SEA = rgb(0x4E7079), MOON = [252, 247, 238], GLOW = rgb(0xF8EBD2);
const TAU = 2 * Math.PI;

export function paint(canvas, { state, width: w, height: h, skyHeight, night, scale, sheet = false }) {
  canvas.width = Math.round(w * scale);
  canvas.height = Math.round(h * scale);
  const ctx = canvas.getContext('2d');
  ctx.scale(canvas.width / w, canvas.height / h);

  const rng = new SeededRandom(Math.max(state.seed, 0) * 7919 + 13);
  const unit = () => rng.unit();
  const gauss = () => {
    const u = Math.max(unit(), 1e-9), v = unit();
    return Math.min(Math.max(Math.sqrt(-2 * Math.log(u)) * Math.cos(TAU * v), -2.2), 2.2);
  };
  const paper = night ? NIGHT : DAY;

  // points are flat triples: x, y, how much this stretch of edge may wander
  const deform = (points, depth, variance, squash = 1) => {
    let pts = points;
    for (let k = 0; k < depth; k++) {
      const out = new Float64Array(pts.length * 2);
      for (let i = 0; i < pts.length; i += 3) {
        const j = (i + 3) % pts.length, o = i * 2;
        const ax = pts[i], ay = pts[i + 1], bx = pts[j], by = pts[j + 1];
        const len = Math.hypot(bx - ax, by - ay), v = (pts[i + 2] + pts[j + 2]) / 2;
        out[o] = ax; out[o + 1] = ay; out[o + 2] = pts[i + 2];
        out[o + 3] = (ax + bx) / 2 + gauss() * len * v * variance;
        out[o + 4] = (ay + by) / 2 + gauss() * len * v * variance * squash;
        out[o + 5] = v * (0.7 + unit() * 0.5);
      }
      pts = out;
    }
    return pts;
  };
  const trace = pts => {
    ctx.beginPath();
    ctx.moveTo(pts[0], pts[1]);
    for (let i = 3; i < pts.length; i += 3) ctx.lineTo(pts[i], pts[i + 1]);
    ctx.closePath();
  };
  const dot = (x, y, r, fill) => {
    ctx.fillStyle = fill;
    ctx.beginPath();
    ctx.arc(x, y, r, 0, TAU);
    ctx.fill();
  };

  const wash = (cx, cy, rx, ry, pigment, alpha, { layers = 22, wet, sides = 10, squash = 1 } = {}) => {
    const coin = unit() < 0.5, isWet = wet ?? coin;
    const color = night ? mix(pigment, NIGHT_PIGMENT, 0.45) : pigment;
    let base = [];
    for (let i = 0; i < sides; i++) {
      const t = i / sides * TAU + unit() * 0.3;
      base.push(cx + Math.cos(t) * rx, cy + Math.sin(t) * ry, 0.4 + unit() * 0.6);
    }
    base = deform(base, 3, 0.4, squash);
    // half the app's layers at twice the strength: very thin ones round off
    // toward pink and green, which these quieter colors can't hide
    const fill = css(color, 1 - (1 - alpha) ** 2), edge = css(mix(color, [40, 30, 30], 0.15), 0.06);
    for (let layer = 0; layer < layers / 2; layer++) {
      trace(deform(base, isWet ? 3 : 2, isWet ? 0.5 : 0.3, squash));
      ctx.fillStyle = fill;
      ctx.fill();
      if (!isWet && layer % 4 === 0) { ctx.strokeStyle = edge; ctx.lineWidth = 0.7; ctx.stroke(); }
    }
  };

  ctx.fillStyle = css(paper, 1);
  ctx.fillRect(0, 0, w, h);

  const p = state.hexes.map(rgb), phase = state.moonPhase;
  const tide = Math.sin(Math.PI * phase);
  const horizon = skyHeight * 0.97 - 45 * tide;

  const stars = (bottom, count) => {
    for (let i = 0; i < count; i++) {
      const x = unit() * w, y = Math.pow(unit(), 1.4) * bottom, r = 0.4 + unit();
      dot(x, y, r, css(MOON, 0.35 + unit() * 0.55));
      if (i % 12 === 0) {
        const g = ctx.createRadialGradient(x, y, 0, x, y, r * 6);
        g.addColorStop(0, css(MOON, 0.25));
        g.addColorStop(1, css(MOON, 0));
        dot(x, y, r * 6, g);
      }
    }
  };
  const texture = () => {
    ctx.fillStyle = ctx.createPattern(grain(), 'repeat');
    ctx.fillRect(0, 0, w, h);
  };

  if (sheet) {
    // a page that opens over the day: a wash of the same sky across the top,
    // in the lighter colors, fading into bare paper where the words begin
    wash(w * 0.25, 30, 260, 110, mix(p[2], paper, 0.3), 0.045);
    wash(w * 0.8, 60, 240, 100, mix(p[1], paper, 0.4), 0.04);
    wash(w * 0.5, 150, 320, 70, mix(p[3], paper, 0.2), 0.05);
    wash(w * 0.6, 210, 300, 40, mix(p[2], paper, 0.45), 0.03, { sides: 12, squash: 0.4 });
    if (night) stars(220, 30);
    const fade = ctx.createLinearGradient(0, 150, 0, 340);
    fade.addColorStop(0, css(paper, 0));
    fade.addColorStop(1, css(paper, 1));
    ctx.fillStyle = fade;
    ctx.fillRect(0, 150, w, h);
    for (let i = 0; i < 14; i++) {
      const x = unit() * w, y = unit() * 240;
      dot(x, y, unit() * 1.3 + 0.4, css(p[i % 4], 0.3));
    }
    return texture();
  }

  // the sky
  const deep = !night && state.darkness > .5 ? 1 : 0, thick = 0.05 + 0.07 * deep;
  // a thin undercoat, so no bare paper shows between the strokes
  const under = ctx.createLinearGradient(0, 0, 0, horizon);
  under.addColorStop(0, css(mix(p[0], p[1], 0.5), night ? 0.2 : 0.45 + 0.45 * deep));
  under.addColorStop(1, css(p[3], 0));
  ctx.fillStyle = under;
  ctx.fillRect(0, 0, w, horizon);
  wash(w * 0.3, 40, 300, 150, mix(p[0], paper, 0.15 * (1 - deep)), thick);
  wash(w * 0.8, 90, 260, 140, mix(p[1], paper, 0.15 * (1 - deep)), thick);
  wash(w * 0.5, horizon * 0.55, 320, 120 + 30 * deep, mix(p[2], mix(p[1], p[0], 0.5), 0.45 * deep), thick);
  wash(w * 0.2, horizon - 60, 260, 90, mix(p[3], paper, 0.05), 0.06);
  wash(w * 0.8, horizon - 40, 240, 70, mix(p[3], paper, 0.05), 0.05);
  if (night) stars(horizon, 70);

  // the moon, in the cycle's phase
  const lit = 0.5 - 0.5 * Math.cos(TAU * phase), mr = 40;
  const mx = w * (0.26 + 0.48 * phase), my = horizon - 72;
  if (night) wash(mx, my, mr * 2.6, mr * 2.4, GLOW, 0.012 + 0.02 * lit, { layers: 18, wet: true });
  else wash(mx, my, mr * 2.2, mr * 2, mix(p[1], p[0], 0.3), 0.014, { layers: 18, wet: true });
  wash(mx, my, mr * 3, mr * 2.6, mix(GLOW, p[3], 0.4), 0.025 * lit, { layers: 16, wet: true });

  const disc = [];
  for (let i = 0; i < 16; i++) {
    const t = i / 16 * TAU;
    disc.push(mx + Math.cos(t) * mr, my + Math.sin(t) * mr, 0.12);
  }
  for (let layer = 0; layer < 18; layer++) {
    trace(deform(disc, 3, 0.12));
    ctx.fillStyle = css(MOON, 0.16);
    ctx.fill();
    if (layer % 6 === 0) { ctx.strokeStyle = css([210, 170, 120], 0.18); ctx.lineWidth = 0.8; ctx.stroke(); }
  }
  const waxing = phase < 0.5, side = waxing ? 1 : -1;
  const k = waxing ? Math.cos(TAU * phase) : -Math.cos(TAU * (phase - 0.5));
  const shadow = [];
  for (let i = 0; i <= 14; i++) {
    const a = -Math.PI / 2 + Math.PI * i / 14;
    shadow.push(mx - side * mr * Math.cos(a) * 1.02, my + mr * Math.sin(a) * 1.02, 0.1);
  }
  for (let i = 14; i >= 0; i--) {
    const a = -Math.PI / 2 + Math.PI * i / 14;
    shadow.push(mx + side * mr * Math.cos(a) * k, my + mr * Math.sin(a), 0.08);
  }
  const shade = night ? mix(NIGHT, p[0], 0.3) : mix(p[1], p[0], 0.4);
  for (let i = 0; i < 14; i++) {
    trace(deform(shadow, 3, 0.1));
    ctx.fillStyle = css(shade, night ? 0.09 : 0.05);
    ctx.fill();
  }

  // the sea
  const order = [3, 2, 1, 2, 0, 1], rows = Math.max(Math.ceil((h - horizon) / 100) + 1, 1);
  for (let i = 0; i < rows; i++) {
    const f = rows > 1 ? i / (rows - 1) : 0;
    const color = mix(mix(p[order[i % 6]], SEA, 0.2 + 0.45 * f), paper, night ? 0.3 : 0.48);
    wash(w * (0.5 + (unit() - 0.5) * 0.4), horizon + 30 + i * 100, 420, 34 + 26 * tide + 14 * f,
      color, 0.03, { sides: 14, squash: 0.35 });
    wash(w * (0.5 + (unit() - 0.5) * 0.8), horizon + 80 + i * 100, 260, 16 + 10 * tide,
      mix(color, SEA, 0.3), 0.026, { wet: false, sides: 12, squash: 0.3 });
  }

  // moonlight on the water
  for (let j = 0; j < 7; j++) {
    const y = horizon + 14 + j * 14 + j * j * 2, half = (36 - j * 4) * (0.4 + lit) * mr / 24;
    if (half < 4) break;
    for (let n = 0; n < 6; n++) {
      const stroke = [], dx = (unit() - 0.5) * 8;
      for (let i = 0; i < 8; i++) {
        const t = i / 8 * TAU;
        stroke.push(mx + dx + Math.cos(t) * half, y + Math.sin(t) * 2.6, 0.3);
      }
      trace(deform(stroke, 2, 0.25));
      ctx.fillStyle = css(GLOW, 0.12 * (1 - j / 8));
      ctx.fill();
    }
  }

  // a flick of the brush
  const drops = Math.trunc(30 + 30 * state.weather);
  for (let i = 0; i < drops; i++) {
    const x = unit() * w, y = unit() * h;
    const r = unit() < 0.85 ? unit() * 1.4 + 0.4 : unit() * 3 + 1.5;
    dot(x, y, r, css(night || i % 3 === 0 ? GLOW : p[i % 4], 0.35));
  }

  texture();
}

let tile;
/** Cold-press paper: faint dark and light flecks. */
function grain() {
  if (tile) return tile;
  tile = document.createElement('canvas');
  tile.width = tile.height = 128;
  const ctx = tile.getContext('2d'), image = ctx.createImageData(128, 128), rng = new SeededRandom(42);
  for (let i = 0; i < 128 * 128; i++) {
    const dark = rng.unit() < 0.5;
    image.data[i * 4 + 3] = Math.trunc(rng.unit() * (dark ? 16 : 14));
    if (!dark) image.data.fill(255, i * 4, i * 4 + 3);
  }
  ctx.putImageData(image, 0, 0);
  return tile;
}
