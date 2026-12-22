import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { open, seal, parseLink, toBase64url, BadRecord } from '../public/partner/crypto.js';
import { SeededRandom } from '../public/partner/paint-state.js';
import { goldenFile, renderGolden } from '../tools/golden.mjs';
import { build } from '../tools/extract.mjs';

const random = n => toBase64url(crypto.getRandomValues(new Uint8Array(n)));
const share = () => ({ id: random(16), key: random(32) });
const record = (over = {}) => ({ v: 1, name: 'june', start: '2026-12-01', cycle: 28, period: 5, grace: 10,
  feelings: [], feltOn: null, updated: '2026-12-21T09:00:00Z', ...over });

test('opens what was sealed', async () => {
  const s = share(), r = record({ feelings: ['low'], feltOn: '2026-12-21' });
  assert.deepEqual(await open(await seal(r, s), s), r);
  // Swift leaves an empty day out altogether
  const { feltOn, ...bare } = record();
  assert.equal((await open(await seal(bare, s), s)).feltOn, null);
});

test('a changed byte, another key or another id fails', async () => {
  const s = share(), blob = await seal(record(), s);
  const changed = blob.slice(0, 40) + (blob[40] === 'A' ? 'B' : 'A') + blob.slice(41);
  await assert.rejects(open(changed, s), BadRecord);
  await assert.rejects(open(blob, { ...s, key: share().key }), BadRecord);
  await assert.rejects(open(blob, { ...s, id: share().id }), BadRecord);
  await assert.rejects(open('nope!', s), BadRecord);
  await assert.rejects(open(await seal(record({ cycle: 0 }), s), s), BadRecord);
});

test('the size never says anything', async () => {
  const s = share(), all = Object.keys(build().feelings);
  const small = await seal(record({ name: 'j' }), s);
  const big = await seal(record({ name: '👩‍❤️‍👩'.repeat(24), feelings: all, feltOn: '2026-12-21' }), s);
  assert.equal(small.length, big.length);
});

test('links', () => {
  const { id, key } = share();
  assert.deepEqual(parseLink(`#${id}.${key}`), { id, key });
  assert.deepEqual(parseLink(`#${id}.${key} `), { id, key });
  assert.deepEqual(parseLink(`#${id}.${key}%20`), { id, key });
  for (const bad of ['', '#', undefined, `#${id}`, `#${id}.${key.slice(1)}`, `#${id}.${key}.x`, `#${key}.${id}`]) {
    assert.equal(parseLink(bad), null, bad);
  }
});

test('random numbers match the 64-bit original', () => {
  const M = (1n << 64n) - 1n;
  for (const seed of [13, 21 * 7919 + 13, 4000000]) {
    let s = (BigInt(seed) + 0x9E3779B97F4A7C15n) & M;
    const rng = new SeededRandom(seed);
    for (let i = 0; i < 5000; i++) {
      s = (s + 0x9E3779B97F4A7C15n) & M;
      let z = s;
      z = ((z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n) & M;
      z = ((z ^ (z >> 27n)) * 0x94D049BB133111EBn) & M;
      z ^= z >> 31n;
      assert.equal(rng.unit(), Number(z >> 11n) / 2 ** 53);
    }
  }
});

test('the shared example is current (run npm run content)', async () => {
  assert.equal(readFileSync(goldenFile, 'utf8'), await renderGolden());
});
