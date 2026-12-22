// Holds one scrambled record per couple, replaced each time. It can't read
// them: the key is only ever in the invite link. Nothing here is logged.
import { createHash, timingSafeEqual } from 'node:crypto';
import { getStore } from '@netlify/blobs';

export const STORE = { name: 'partner', consistency: 'strong' };
export const config = {
  path: '/api/partner',
  rateLimit: { windowLimit: 60, windowSize: 60, aggregateBy: ['ip', 'domain'] },
};

const LIMIT = 4096;
const isId = s => typeof s === 'string' && /^[\w-]{22}$/.test(s);
const isToken = s => typeof s === 'string' && /^[\w-]{43}$/.test(s);
// nonce + 1024 bytes + tag, in base64url: always exactly this long
const isBlob = s => typeof s === 'string' && /^[\w-]{1403}$/.test(s);

const hash = token => createHash('sha256').update(token).digest('base64url');
const owns = (saved, token) => timingSafeEqual(Buffer.from(saved.owner), Buffer.from(hash(token)));

const headers = { 'Cache-Control': 'no-store' };
const reply = (status, body) => body
  ? Response.json(body, { status, headers }) : new Response(null, { status, headers });

export async function handle(request, store, now = Date.now()) {
  if (request.method !== 'POST') return reply(405);
  let body;
  try {
    const text = await request.text();
    if (text.length > LIMIT) return reply(400);
    body = JSON.parse(text);
  } catch { return reply(400); }
  if (!body || !isId(body.id)) return reply(400);
  const { op, id, token, blob } = body;

  if (op === 'get') {
    const saved = await store.get(id, { type: 'json' });
    return saved ? reply(200, { blob: saved.blob, at: saved.at }) : reply(404);
  }
  if (op === 'put') {
    if (!isToken(token) || !isBlob(blob)) return reply(400);
    const record = { blob, owner: hash(token), at: new Date(now).toISOString() };
    const saved = await store.get(id, { type: 'json' });
    if (!saved) {
      // only the first one in owns the id
      const { modified } = await store.setJSON(id, record, { onlyIfNew: true });
      if (modified) return reply(204);
      const winner = await store.get(id, { type: 'json' });
      if (!winner || !owns(winner, token)) return reply(403);
    } else if (!owns(saved, token)) return reply(403);
    await store.setJSON(id, record);
    return reply(204);
  }
  if (op === 'delete') {
    if (!isToken(token)) return reply(400);
    const saved = await store.get(id, { type: 'json' });
    if (saved && !owns(saved, token)) return reply(403);
    if (saved) await store.delete(id);
    return reply(204);
  }
  return reply(400);
}

export default request => handle(request, getStore(STORE));
