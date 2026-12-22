// Once a day, deletes records nobody has updated in 120 days. The app sends a
// fresh one every week while it's being opened, so these are abandoned.
import { getStore } from '@netlify/blobs';
import { STORE } from './partner.mjs';

export const config = { schedule: '@daily' };
export const KEEP_DAYS = 120;

export async function sweep(store, now = Date.now()) {
  let gone = 0;
  for await (const page of store.list({ paginate: true })) {
    for (const { key } of page.blobs) {
      const saved = await store.get(key, { type: 'json' });
      if (saved && now - Date.parse(saved.at) > KEEP_DAYS * 864e5) {
        await store.delete(key);
        gone++;
      }
    }
  }
  return gone;
}

export default async () => { await sweep(getStore(STORE)); };
