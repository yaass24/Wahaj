import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { type, detectScript, segmentByScript, nativeFontFor, nativeDisplayFont, fontWeight } from '../packages/design-tokens/src/index.ts';
test('approved weights only', () => assert.deepEqual(Object.values(fontWeight), [400, 500, 600, 700, 800]));
test('role weights and families', () => {
  assert.equal(type.body.weight, 400); assert.equal(type.nav.weight, 500); assert.equal(type.button.weight, 500);
  assert.equal(type.h1.family, 'display'); assert.equal(type.display.weight, 800); assert.equal(type.body.family, 'text');
  for (const v of Object.values(type)) assert.ok(v.family === 'display' ? [700, 800].includes(v.weight) : [400, 500, 600].includes(v.weight));
});
test('accessible sizes and Arabic-friendly line spacing', () => { for (const [k, v] of Object.entries(type)) { assert.ok(v.size >= 12, k); assert.ok(v.lineHeight / v.size >= (v.family === 'display' ? 1.25 : 1.4), k); } });
test('detects script by first strong char', () => {
  assert.equal(detectScript('مرحبا WAHAJ'), 'ar'); assert.equal(detectScript('WAHAJ وهج'), 'en');
  assert.equal(detectScript('123 !', 'en'), 'en'); assert.equal(detectScript('2026 تصميم'), 'ar');
});
test('segments mixed text into runs', () => {
  assert.deepEqual(segmentByScript('مصممة UI/UX في الرياض'), [
    { text: 'مصممة ', script: 'ar' }, { text: 'UI/UX ', script: 'en' }, { text: 'في الرياض', script: 'ar' }]);
});
test('native font names', () => { assert.equal(nativeFontFor('وهج', 500), 'ReadexPro_500Medium'); assert.equal(nativeDisplayFont(800), 'Alexandria_800ExtraBold'); });
test('web self-hosts only Alexandria + Readex Pro (no IBM Plex / Talheen)', () => {
  const css = readFileSync('site/vendor/fonts/fonts.css', 'utf8');
  assert.ok(/font-family: 'Alexandria'/.test(css) && /font-family: 'Readex Pro'/.test(css));
  assert.ok(!/IBM Plex|Talheen/.test(css + readFileSync('site/wahaj.css', 'utf8')));
});
