// What the hormones and the body are doing on any day of the cycle: the app's
// HormoneModel and CycleBlend. Shapes scaled to this cycle, not lab values.

export const HORMONES = ['estrogen', 'progesterone', 'testosterone', 'lh', 'fsh'];
/** The app's body signals, in its order. */
export const SIGNALS = ['strength', 'recovery', 'metabolism', 'temperature', 'sleep', 'digestion', 'mood', 'focus', 'libido'];

const g = (x, m, s) => Math.exp(-((x - m) ** 2) / (2 * s * s));
const clamp = (v, low, high) => Math.min(Math.max(v, low), high);

export function makeBody(cycle, content) {
  const length = Math.max(cycle.cycle, 1), ovX = (cycle.ovulationDay - 0.5) / length;
  const lutMid = ovX + (1 - ovX) * 0.5, lutW = (1 - ovX) * 0.26;

  /** 0 to 1, at a place along the cycle from 0 to 1. */
  const at = (h, x) => ({
    estrogen: () => 0.1 + 0.8 * g(x, ovX - 0.03, 0.075) + 0.3 * g(x, lutMid, lutW),
    progesterone: () => 0.05 + 0.8 * g(x, lutMid, lutW),
    testosterone: () => 0.3 + 0.45 * g(x, ovX - 0.02, 0.07),
    lh: () => 0.06 + 0.9 * g(x, ovX - 0.02, 0.022),
    fsh: () => 0.18 + 0.22 * g(x, 0.03, 0.07) + 0.15 * g(x, 1, 0.05) + 0.4 * g(x, ovX - 0.02, 0.025),
  })[h]();
  const level = (h, day) => at(h, (clamp(day, 1, length) - 0.5) / length);

  const trend = (h, day) => {
    const d = clamp(day, 1, length), change = at(h, (d + 0.5) / length) - at(h, (d - 1.5) / length);
    return change > 0.03 ? ['↑', 'rising'] : change < -0.03 ? ['↓', 'falling'] : ['→', 'steady'];
  };
  const hormoneWord = (h, day) => {
    const v = level(h, day);
    return v >= 0.8 ? 'peak' : v >= 0.5 ? 'high' : v >= 0.25 ? 'moderate' : 'low';
  };

  // each moment's numbers sit on its middle day, and the days between blend
  const anchors = Object.entries(content.moments).flatMap(([id, m]) => {
    const r = cycle.days(id);
    return r ? [{ at: (r[0] + r[1]) / 2, m }] : [];
  }).sort((a, b) => a.at - b.at);
  anchors.unshift({ ...anchors.at(-1), at: anchors.at(-1).at - length });
  anchors.push({ ...anchors[1], at: anchors[1].at + length });

  const read = (m, signal) => signal === 'energy' ? m.energy : m.forecast[signal];
  const value = (signal, rawDay) => {
    const day = clamp(rawDay, 1, length);
    const i = anchors.findIndex((a, k) => k + 1 < anchors.length && a.at <= day && day <= anchors[k + 1].at);
    const a = anchors[i], b = anchors[i + 1], span = b.at - a.at;
    const t = span > 0 ? (day - a.at) / span : 0, from = read(a.m, signal);
    return from + (read(b.m, signal) - from) * t;
  };

  const word = (signal, day) => {
    const v = value(signal, day);
    switch (signal) {
      case 'energy': return content.moments[cycle.moment(day)].energyLabel;
      case 'metabolism': return v >= 0.75 ? 'a little higher' : v >= 0.5 ? 'rising' : 'baseline';
      case 'temperature': return v >= 0.7 ? 'raised' : v >= 0.45 ? 'rising' : 'baseline';
      case 'digestion': return v >= 0.7 ? 'easy' : v >= 0.45 ? 'slower' : 'touchy';
      case 'sleep': return v >= 0.75 ? 'deep' : v >= 0.5 ? 'steady' : 'lighter';
      default: return v >= 0.85 ? 'peak' : v >= 0.65 ? 'high' : v >= 0.45 ? 'moderate' : 'low';
    }
  };

  return { length, at, level, trend, hormoneWord, value, word };
}
