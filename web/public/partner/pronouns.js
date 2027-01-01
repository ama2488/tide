// The lines are written about "she". This says them about "he" or "they" instead.

// "her" is "him" before these, and at the end of a phrase. Before anything else it's "his".
const HIM = ['a', 'absorb', 'and', 'at', 'come', 'do', 'flowers', 'full', 'it’s', 'of', 'rebuild', 'she', 'sleep', 'something', 'somewhere',
  'talk', 'the', 'to', 'warmer', 'well', 'what', 'you’re', 'your'];
const HIM_BEFORE = new RegExp(`\\bher\\b(?= (?:${HIM.join('|')})(?![\\w’])|(?! ?[\\w’{]))`, 'g');

const WORDS = {
  he: { him: 'him', his: 'his', hisOwn: 'his', himself: 'himself', he: 'he' },
  they: { him: 'them', his: 'their', hisOwn: 'theirs', himself: 'themselves', he: 'they' },
};
/** What follows "she" that changes after "they". Anything else stays as it is. */
const PLURAL = { has: 'have', 'doesn’t': 'don’t', asks: 'ask', feels: 'feel', gets: 'get', kicks: 'kick', likes: 'like', looks: 'look',
  loves: 'love', means: 'mean', notices: 'notice', runs: 'run', says: 'say', seems: 'seem', sends: 'send', tells: 'tell', wants: 'want' };

export function speak(text, pronouns) {
  const w = Object.hasOwn(WORDS, pronouns) ? WORDS[pronouns] : null;
  if (!w) return text;
  let out = text.replace(HIM_BEFORE, w.him).replace(/\bher\b/g, w.his).replace(/\bhers\b/g, w.hisOwn).replace(/\bherself\b/g, w.himself)
    .replace(/\bwomen\b/g, 'people').replace(/\bwoman\b/g, 'person');
  if (pronouns === 'they') {
    out = out.replace(/\bshe wants (.*?), then wants\b/g, 'she wants $1, then want')
      .replace(/\bshe’s (been|done)\b/g, 'they’ve $1').replace(/\b(she’s .*?) or has\b/g, '$1 or have').replace(/\bshe’s\b/g, 'they’re')
      .replace(/\bshe (only )?([\w’]+)/g, (all, only = '', verb) => `they ${only}${Object.hasOwn(PLURAL, verb) ? PLURAL[verb] : verb}`);
  }
  return out.replace(/\bshe\b/g, w.he);
}

/** Every line in something, said the same way. */
export function speakAll(value, pronouns) {
  if (typeof value === 'string') return speak(value, pronouns);
  if (Array.isArray(value)) return value.map(v => speakAll(v, pronouns));
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, speakAll(v, pronouns)]));
  return value;
}
