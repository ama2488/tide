// Writes what the page works out for many days, plus one scrambled example, so
// the app's tests can check that both sides agree (PartnerGoldenTests.swift).
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { build } from './extract.mjs';
import { makeCycle, dayNumber, dayString } from '../public/partner/cycle.js';
import { makeBody, HORMONES, SIGNALS } from '../public/partner/body.js';
import { pageFor } from '../public/partner/words.js';
import { paintState, SeededRandom } from '../public/partner/paint-state.js';
import { seal } from '../public/partner/crypto.js';

export const goldenFile = new URL('../../TideTests/Fixtures/partner-golden.json', import.meta.url);

export async function golden() {
  const content = build();
  const days = [];
  for (const [cycle, period] of [[28, 5], [21, 3], [24, 6], [35, 7], [45, 10], [21, 8]]) {
    for (const grace of [0, 10]) {
      const record = { v: 1, name: 'june', start: '2026-10-20', cycle, period, grace, feelings: [], feltOn: null };
      const c = makeCycle(record), body = makeBody(c, content), round = v => Math.round(v * 1e6) / 1e6;
      for (let i = 0; i < cycle + 14; i++) {
        const day = dayString(dayNumber(record.start) + i), n = c.cycleDay(day);
        const page = pageFor(record, day, content);
        days.push({ cycle, period, grace, day, cycleDay: n, moment: c.moment(n), window: c.window(n),
          until: c.daysUntilPeriod(day), dayInMoment: c.dayInMoment(day), line: page.periodLine,
          dinner: page.cook.title.replace(/’/g, "'"), energy: page.energy.label,
          hexes: paintState(c, n, content).hexes,
          hormones: HORMONES.map(h => round(body.level(h, n))), trends: HORMONES.map(h => body.trend(h, n)[1]),
          hormoneWords: HORMONES.map(h => body.hormoneWord(h, n)),
          signals: SIGNALS.map(s => round(body.value(s, n))), signalWords: SIGNALS.map(s => body.word(s, n)) });
      }
    }
  }
  const share = { id: 'AAECAwQFBgcICQoLDA0ODw', key: 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8' };
  const record = { v: 1, name: 'june 🌙', start: '2026-12-01', cycle: 28, period: 5, grace: 10,
    feelings: ['tired', 'irritable'], feltOn: '2026-12-21', updated: '2026-12-21T09:00:00Z' };
  const rng = new SeededRandom(13);
  return {
    start: '2026-10-20', days,
    random: Array.from({ length: 100 }, () => rng.unit()),
    example: { ...share, record, blob: await seal(record, share, new Uint8Array(12).fill(7)) },
  };
}

export async function renderGolden() {
  const { days, ...rest } = await golden();
  return `{"days":[\n${days.map(d => JSON.stringify(d)).join(',\n')}\n],\n${JSON.stringify(rest).slice(1)}\n`;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) writeFileSync(goldenFile, await renderGolden());
