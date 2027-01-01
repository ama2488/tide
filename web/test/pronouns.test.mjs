import test from 'node:test';
import assert from 'node:assert/strict';
import { build } from '../tools/extract.mjs';
import { speak, speakAll } from '../public/partner/pronouns.js';

const content = build(), lines = new Set();
(function walk(o) { if (typeof o === 'string') lines.add(o); else if (o && typeof o === 'object') Object.values(o).forEach(walk); })(content);

test('says it about him, or them', () => {
  for (const [she, he, they] of [
    ['take her at her word', 'take him at his word', 'take them at their word'],
    ['she wants you close, then wants space', 'he wants you close, then wants space', 'they want you close, then want space'],
    ['she’s sad, and nothing happened', 'he’s sad, and nothing happened', 'they’re sad, and nothing happened'],
    ['celebrate something she’s done', 'celebrate something he’s done', 'celebrate something they’ve done'],
    ['so it’s really hers.', 'so it’s really his.', 'so it’s really theirs.'],
    ['sure of herself', 'sure of himself', 'sure of themselves'],
    ['protein and fiber keep her full for longer.', 'protein and fiber keep him full for longer.', 'protein and fiber keep them full for longer.'],
    ['help her sleep well tonight', 'help him sleep well tonight', 'help them sleep well tonight'],
    ['bring her flowers', 'bring him flowers', 'bring them flowers'],
    ['remind her of something', 'remind him of something', 'remind them of something'],
    ['whatever she’s been craving', 'whatever he’s been craving', 'whatever they’ve been craving'],
    ['she’s sore, bloated or has a headache', 'he’s sore, bloated or has a headache', 'they’re sore, bloated or have a headache'],
    ['room for her closest people', 'room for his closest people', 'room for their closest people'],
    ['some women feel it', 'some people feel it', 'some people feel it'],
  ]) assert.deepEqual([speak(she, 'she'), speak(she, 'he'), speak(she, 'they')], [she, he, they]);
});

test('unknown or missing pronouns leave the lines as written', () => {
  for (const p of [undefined, null, 'she', 'constructor', 7]) assert.deepEqual(speakAll(content, p), content);
});

test('no line is left half changed', () => {
  for (const t of lines) for (const p of ['he', 'they']) {
    const said = speak(t, p);
    assert.doesNotMatch(said, /\b(she|her|hers|herself|wom[ae]n)\b/, t);
  }
});

// A new line can bring a word these haven't met. Read how it comes out, then add it here or in pronouns.js.
test('every "her" and "she" in the lines is one that has been read', () => {
  const after = (word, p) => new Set([...lines].flatMap(t => [...t.matchAll(new RegExp(`\\b${word} ([\\w’]+)`, 'g'))]
    .filter(m => p(t, m)).map(m => m[1])));
  const his = after('her', (t, m) => !speak(t.slice(m.index), 'he').startsWith('him'));
  const verbs = after('she', (t, m) => speak(t.slice(m.index), 'they').startsWith(`they ${m[1]}`));
  assert.deepEqual([...his].sort(), ['appetite', 'body', 'brain', 'closest', 'clothes', 'energy', 'favorite', 'focus', 'hands', 'hormones', 'lead', 'list', 'load', 'mind', 'mood', 'most', 'own', 'period', 'pick', 'project', 'stomach', 'temperature', 'word']);
  assert.deepEqual([...verbs].sort(), ['can', 'felt', 'had', 'handled', 'liked', 'may', 'only']);
});
