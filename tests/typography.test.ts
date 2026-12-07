import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type, detectScript, segmentByScript, nativeFontFor, fontWeight } from '../packages/design-tokens/src/index.ts';
test('approved weights only', () => assert.deepEqual(Object.values(fontWeight), [400, 500, 600, 700]));
test('role weights', () => {
  assert.equal(type.body.weight, 400); assert.equal(type.nav.weight, 500); assert.equal(type.button.weight, 500);
  assert.equal(type.h2.weight, 600); assert.equal(type.h1.weight, 700); assert.equal(type.display.weight, 700);
});
test('accessible sizes and line spacing', () => { for (const [k, v] of Object.entries(type)) { assert.ok(v.size >= 12, k); assert.ok(v.lineHeight / v.size >= 1.3, k); } });
test('detects script by first strong char', () => {
  assert.equal(detectScript('مرحبا WAHAJ'), 'ar'); assert.equal(detectScript('WAHAJ وهج'), 'en');
  assert.equal(detectScript('123 !', 'en'), 'en'); assert.equal(detectScript('2026 تصميم'), 'ar');
});
test('segments mixed text into runs', () => {
  assert.deepEqual(segmentByScript('مصممة UI/UX في الرياض'), [
    { text: 'مصممة ', script: 'ar' }, { text: 'UI/UX ', script: 'en' }, { text: 'في الرياض', script: 'ar' }]);
  assert.equal(segmentByScript('Hello, world').length, 1);
});
test('native font names', () => {
  assert.equal(nativeFontFor('وهج', 700), 'IBMPlexSansArabic_700Bold'); assert.equal(nativeFontFor('Explore', 500), 'IBMPlexSans_500Medium');
});
