import { test } from 'node:test';
import assert from 'node:assert/strict';
import { palette, color } from '../packages/design-tokens/src/index.ts';
const lum = (h: string) => { const c = [1,3,5].map(i => parseInt(h.slice(i,i+2),16)/255).map(v => v <= 0.03928 ? v/12.92 : ((v+0.055)/1.055)**2.4); return 0.2126*c[0]+0.7152*c[1]+0.0722*c[2]; };
const ratio = (a: string, b: string) => { const [x,y] = [lum(a),lum(b)].sort((p,q)=>q-p); return (x+0.05)/(y+0.05); };
test('approved palette only', () => assert.deepEqual(Object.values(palette), ['#6B0F2B','#FFFFFF','#F7F7F7','#E5E5E5','#171717','#737373','#FFBD24']));
test('WCAG AA: text on white', () => assert.ok(ratio(color.text, '#FFFFFF') >= 4.5));
test('WCAG AA: muted text on white', () => assert.ok(ratio(color.textMuted, '#FFFFFF') >= 4.5));
// #737373 on #F7F7F7 is ~4.4:1 — below AA for body text. Rule: secondary text on gray surfaces uses color.text, or 18px+ only.
test('muted on gray is only large-text safe (documented rule)', () => { const r = ratio(color.textMuted, '#F7F7F7'); assert.ok(r >= 3 && r < 4.5); });
test('WCAG AA: white on burgundy (sidebar, buttons)', () => assert.ok(ratio('#FFFFFF', color.primary) >= 4.5));
test('no legacy colours remain', () => { const s = JSON.stringify({palette,color}).toUpperCase(); for (const c of ['#0D47A1','#C75B1A','#6B8F71','#E8DCC6','#0B1F3B','#FFC52E']) assert.ok(!s.includes(c), c); });
