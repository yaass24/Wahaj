import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { palette, color, colorDark, neutral } from '../packages/design-tokens/src/index.ts';
const lum = (h: string) => { const c = [1,3,5].map(i => parseInt(h.slice(i,i+2),16)/255).map(v => v <= 0.03928 ? v/12.92 : ((v+0.055)/1.055)**2.4); return 0.2126*c[0]+0.7152*c[1]+0.0722*c[2]; };
const ratio = (a: string, b: string) => { const [x,y] = [lum(a),lum(b)].sort((p,q)=>q-p); return (x+0.05)/(y+0.05); };
test('official palette only (2026-12-15)', () => assert.deepEqual(Object.values(palette), ['#0B1F3B','#6B0F2B','#E8DCC6','#F8F7F4','#FFFFFF']));
for (const bg of ['#FFFFFF', '#F8F7F4', '#E8DCC6']) {
  test(`AA text on ${bg}`, () => assert.ok(ratio(color.text, bg) >= 4.5));
  test(`AA muted text on ${bg}`, () => assert.ok(ratio(color.textMuted, bg) >= 4.5));
}
test('AA subtle text on white and off-white', () => { assert.ok(ratio(color.textSubtle, '#FFFFFF') >= 4.5); assert.ok(ratio(color.textSubtle, '#F8F7F4') >= 4.5); });
test('AA white on navy buttons and burgundy sidebar', () => { assert.ok(ratio('#FFFFFF', color.primary) >= 4.5); assert.ok(ratio('#FFFFFF', color.navBg) >= 4.5); });
test('AA burgundy accent text on white, off-white and burgundy tint', () => { for (const bg of ['#FFFFFF', '#F8F7F4', neutral.burgundyTint]) assert.ok(ratio(color.accent, bg) >= 4.5, bg); });
test('form field boundary ≥3:1 (WCAG 1.4.11)', () => assert.ok(ratio(color.field, '#FFFFFF') >= 3));
test('semantic colours readable on their backgrounds', () => { assert.ok(ratio(color.success, color.successBg) >= 4.5); assert.ok(ratio(color.warning, color.warningBg) >= 4.5); assert.ok(ratio(color.danger, color.dangerBg) >= 4.5); });
test('dark theme AA', () => { assert.ok(ratio(colorDark.text, colorDark.bg) >= 4.5); assert.ok(ratio(colorDark.textSubtle, colorDark.surface) >= 4.5); assert.ok(ratio(colorDark.accent, colorDark.surface) >= 4.5); assert.ok(ratio(colorDark.onPrimary, colorDark.primary) >= 4.5); });
test('deprecated JAMRA / legacy colours are gone from tokens and site styles', () => {
  const css = ['site/wahaj.css', 'site/app.css', 'site/home.css', 'site/pages.css', 'site/app.js', 'site/landing.js'].map(f => readFileSync(f, 'utf8')).join('').toUpperCase();
  const tok = JSON.stringify({ palette, color, colorDark }).toUpperCase();
  for (const c of ['#E8641B', '#FFBD24', '#001D3E', '#F6EEE4', '#FFF1CC', '#F4E7EC', '#FCF8F5', '#FFC52E']) { assert.ok(!tok.includes(c), c); assert.ok(!css.includes(c), c); }
});
