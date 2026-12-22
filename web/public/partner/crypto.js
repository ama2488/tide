// Opens the scrambled record. The key only ever lives in the link's "#" part,
// which browsers don't send anywhere, and in this page's memory.

export class BadRecord extends Error {}

export const RECORD_BYTES = 1024;
const text = new TextEncoder();

export function fromBase64url(s) {
  const bin = atob(s.replace(/-/g, '+').replace(/_/g, '/'));
  return Uint8Array.from(bin, c => c.charCodeAt(0));
}

export function toBase64url(bytes) {
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

/** "#id.key" -> {id, key}, or null for anything cut off or mistyped. */
export function parseLink(hash) {
  const m = /^#?([\w-]{22})\.([\w-]{43})$/.exec((hash || '').trim().replace(/(%20)+$/, ''));
  return m ? { id: m[1], key: m[2] } : null;
}

const importKey = (key, use) => crypto.subtle.importKey('raw', fromBase64url(key), 'AES-GCM', false, [use]);

export async function open(blob, { id, key }) {
  try {
    const bytes = fromBase64url(blob);
    const plain = await crypto.subtle.decrypt(
      { name: 'AES-GCM', iv: bytes.slice(0, 12), additionalData: text.encode(id) },
      await importKey(key, 'decrypt'), bytes.slice(12));
    return check(JSON.parse(new TextDecoder().decode(plain)));
  } catch {
    throw new BadRecord('could not open the record');
  }
}

/** What the app does when it sends. Here for the tests and the shared example. */
export async function seal(record, { id, key }, iv = crypto.getRandomValues(new Uint8Array(12))) {
  const json = text.encode(JSON.stringify(record));
  if (json.length > RECORD_BYTES) throw new Error('record too long');
  const padded = new Uint8Array(RECORD_BYTES).fill(32);
  padded.set(json);
  const sealed = new Uint8Array(await crypto.subtle.encrypt(
    { name: 'AES-GCM', iv, additionalData: text.encode(id) }, await importKey(key, 'encrypt'), padded));
  const out = new Uint8Array(12 + sealed.length);
  out.set(iv);
  out.set(sealed, 12);
  return toBase64url(out);
}

function check(r) {
  const whole = (n, low, high) => Number.isInteger(n) && n >= low && n <= high;
  const ok = r && r.v === 1 && typeof r.name === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(r.start)
    && whole(r.cycle, 10, 120) && whole(r.period, 1, 15) && whole(r.grace, 0, 30) && Array.isArray(r.feelings);
  if (!ok) throw new Error('unexpected record');
  return { ...r, feltOn: r.feltOn ?? null };
}
