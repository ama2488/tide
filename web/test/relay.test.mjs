import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { getStore } from '@netlify/blobs';
import { BlobsServer } from '@netlify/blobs/server';
import { handle } from '../functions/partner.mjs';
import { sweep } from '../functions/partner-sweep.mjs';
import { toBase64url, seal, open } from '../public/partner/crypto.js';

let server, store, directory;
before(async () => {
  directory = await mkdtemp(join(tmpdir(), 'partner-'));
  server = new BlobsServer({ directory, token: 'local' });
  const { port } = await server.start();
  const url = `http://localhost:${port}`;
  store = getStore({ name: 'partner', siteID: 'site', token: 'local', edgeURL: url, uncachedEdgeURL: url, consistency: 'strong' });
});
after(async () => { await server.stop(); await rm(directory, { recursive: true, force: true }); });

const random = n => toBase64url(crypto.getRandomValues(new Uint8Array(n)));
const share = () => ({ id: random(16), key: random(32), token: random(32) });
const record = name => ({ v: 1, name, start: '2026-12-01', cycle: 28, period: 5, grace: 10, feelings: [], feltOn: null });
const send = (body, now) => handle(new Request('https://x/api/partner', {
  method: 'POST', body: typeof body === 'string' ? body : JSON.stringify(body) }), store, now);

test('put, get, replace, delete', async () => {
  const s = share();
  assert.equal((await send({ op: 'get', id: s.id })).status, 404);
  assert.equal((await send({ op: 'put', id: s.id, token: s.token, blob: await seal(record('june'), s) })).status, 204);
  assert.equal((await send({ op: 'put', id: s.id, token: s.token, blob: await seal(record('juniper'), s) })).status, 204);
  const got = await send({ op: 'get', id: s.id });
  assert.equal(got.headers.get('cache-control'), 'no-store');
  assert.equal((await open((await got.json()).blob, s)).name, 'juniper');
  assert.deepEqual(Object.keys(await store.get(s.id, { type: 'json' })).sort(), ['at', 'blob', 'owner']);
  assert.ok(!JSON.stringify(await store.get(s.id, { type: 'json' })).includes(s.token));
  assert.equal((await send({ op: 'delete', id: s.id, token: s.token })).status, 204);
  assert.equal((await send({ op: 'delete', id: s.id, token: s.token })).status, 204);
  assert.equal((await send({ op: 'get', id: s.id })).status, 404);
});

test('someone with only the link can read, not change or delete', async () => {
  const s = share(), other = share(), blob = await seal(record('june'), s);
  await send({ op: 'put', id: s.id, token: s.token, blob });
  assert.equal((await send({ op: 'put', id: s.id, token: other.token, blob })).status, 403);
  assert.equal((await send({ op: 'delete', id: s.id, token: other.token })).status, 403);
  assert.equal((await send({ op: 'get', id: s.id })).status, 200);
});

test('refuses anything that is not a record', async () => {
  const s = share(), blob = await seal(record('june'), s);
  for (const body of ['', 'null', '[]', '{', 'x'.repeat(5000), { op: 'get' }, { op: 'get', id: '../../etc' },
    { op: 'nope', id: s.id }, { op: 'put', id: s.id, token: s.token, blob: blob.slice(1) },
    { op: 'put', id: s.id, token: 'short', blob }, { op: 'delete', id: s.id }]) {
    assert.equal((await send(body)).status, 400, JSON.stringify(body).slice(0, 60));
  }
  assert.equal((await handle(new Request('https://x/api/partner'), store)).status, 405);
});

test('two first writes at once leave one owner', async () => {
  const a = share(), b = share(), blob = await seal(record('june'), a);
  await send({ op: 'put', id: a.id, token: a.token, blob });
  // b looked just before a's write landed
  let looks = 0;
  const racing = { get: (...x) => looks++ ? store.get(...x) : null, setJSON: (...x) => store.setJSON(...x) };
  const late = body => handle(new Request('https://x', { method: 'POST', body: JSON.stringify(body) }), racing);
  assert.equal((await late({ op: 'put', id: a.id, token: b.token, blob })).status, 403);
  assert.equal((await send({ op: 'put', id: a.id, token: a.token, blob })).status, 204);
});

test('the sweep takes what is past 120 days and leaves the rest', async () => {
  const now = Date.parse('2026-12-22T00:00:00Z'), old = share(), recent = share();
  for (const [s, days] of [[old, 121], [recent, 119]]) {
    await send({ op: 'put', id: s.id, token: s.token, blob: await seal(record('june'), s) }, now - days * 864e5);
  }
  await sweep(store, now);
  assert.equal((await send({ op: 'get', id: old.id })).status, 404);
  assert.equal((await send({ op: 'get', id: recent.id })).status, 200);
});
