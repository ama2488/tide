// Which colors and moon a day has (PaintingState.swift), and the seeded random
// numbers (SeededRandom) that make both phones paint the same picture.

const U64 = (1n << 64n) - 1n;

/** The app's splitmix64, on pairs of 32-bit halves so it's fast enough to paint with. */
export class SeededRandom {
  constructor(seed) {
    const s = (BigInt(seed) + 0x9E3779B97F4A7C15n) & U64;
    this.h = Number(s >> 32n) | 0;
    this.l = Number(s & 0xFFFFFFFFn) | 0;
  }

  unit() {
    // state += 0x9E3779B97F4A7C15
    const l0 = (this.l >>> 0) + 0x7F4A7C15;
    this.l = l0 | 0;
    this.h = (this.h + 0x9E3779B9 + (l0 > 0xFFFFFFFF ? 1 : 0)) | 0;
    let h = this.h, l = this.l;
    [h, l] = mul(h ^ (h >>> 30), l ^ ((l >>> 30) | (h << 2)), 0xBF58476D, 0x1CE4E5B9);
    [h, l] = mul(h ^ (h >>> 27), l ^ ((l >>> 27) | (h << 5)), 0x94D049BB, 0x133111EB);
    l = l ^ ((l >>> 31) | (h << 1));
    h = h ^ (h >>> 31);
    // the top 53 bits, as a number from 0 up to 1
    return ((h >>> 0) * 2097152 + ((l >>> 0) >>> 11)) / 9007199254740992;
  }
}

/** The low 64 bits of a 64-bit product. */
function mul(ah, al, bh, bl) {
  const a0 = al & 0xFFFF, a1 = al >>> 16, b0 = bl & 0xFFFF, b1 = bl >>> 16;
  const p00 = a0 * b0, p01 = a0 * b1, p10 = a1 * b0, p11 = a1 * b1;
  const mid = (p00 >>> 16) + (p01 & 0xFFFF) + (p10 & 0xFFFF);
  const low = ((mid & 0xFFFF) << 16) | (p00 & 0xFFFF);
  const carry = p11 + (p01 >>> 16) + (p10 >>> 16) + (mid >>> 16);
  return [(carry + Math.imul(al, bh) + Math.imul(ah, bl)) | 0, low | 0];
}

const mix = (a, b, t) => [16, 8, 0].reduce((out, shift) => {
  const ca = (a >>> shift) & 0xFF, cb = (b >>> shift) & 0xFF;
  return out | (Math.round(ca + (cb - ca) * t) << shift);
}, 0);

/** Colors blend from moment to moment, so every day of the cycle has its own. */
export function paintState(cycle, rawDay, content) {
  const length = cycle.cycle;
  const day = Math.min(Math.max(rawDay, 1), length);
  const own = content.moments[cycle.moment(day)];

  const anchors = Object.entries(content.moments).flatMap(([id, m]) => {
    const r = cycle.days(id);
    return r ? [{ at: (r[0] + r[1]) / 2, hexes: m.palette, dark: m.dark }] : [];
  }).sort((a, b) => a.at - b.at);
  const first = anchors[0], last = anchors.at(-1);
  anchors.unshift({ ...last, at: last.at - length });
  anchors.push({ ...first, at: first.at + length });

  let hexes = own.palette, darkness = own.dark;
  const i = anchors.findIndex((a, k) => k + 1 < anchors.length && a.at <= day && day <= anchors[k + 1].at);
  if (i >= 0) {
    const a = anchors[i], b = anchors[i + 1], span = b.at - a.at;
    const u = span > 0 ? (day - a.at) / span : 0, t = u * u * (3 - 2 * u);
    hexes = a.hexes.map((h, k) => mix(h, b.hexes[k], t));
    darkness = a.dark + (b.dark - a.dark) * t;
  }

  const phase = cycle.phase(day), id = cycle.moment(day);
  const [from, to] = {
    menstrual: [1, cycle.period], follicular: [cycle.period + 1, cycle.ovulationDay - 2],
    ovulatory: [cycle.ovulationDay - 1, cycle.ovulationDay + 1], luteal: [cycle.ovulationDay + 2, length],
  }[phase];
  const growth = Math.min(Math.max(rawDay - from + 0.5, 0) / Math.max(to - from + 1, 1), 1);
  const weather = {
    menstrual: 1 - 0.6 * growth, follicular: 0.3 + 0.7 * growth, ovulatory: 0.65 + 0.35 * growth,
    luteal: id === 'beforeBleeding' ? 0.45 : 0.25 + 0.75 * growth,
  }[phase];

  return { hexes, darkness, weather, moonPhase: Math.min((day - 1) / length, 0.999), seed: rawDay };
}
