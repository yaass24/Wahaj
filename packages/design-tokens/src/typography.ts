/**
 * Official WAHAJ typography (approved 2026-12-15).
 * Alexandria 700/800 — display: headlines, section titles.
 * Readex Pro 400/500/600 — text: body, navigation, forms, buttons, labels.
 * Both families cover Arabic and Latin, so one system serves ar (RTL) and en (LTR).
 * The handwritten logo is an image asset and is never set in these fonts.
 */
export const fontWeight = { regular: 400, medium: 500, semibold: 600, bold: 700, extrabold: 800 } as const;

export const fontFamilyDisplay = "'Alexandria', 'Readex Pro', system-ui, sans-serif";
export const fontFamilyText = "'Readex Pro', system-ui, -apple-system, 'Segoe UI', sans-serif";
/** @deprecated alias kept for callers of the old single-family API */
export const fontFamilyWeb = fontFamilyText;

/** Native: font names registered via expo-font (@expo-google-fonts/alexandria and /readex-pro). Same family for both scripts. */
const display = { 700: 'Alexandria_700Bold', 800: 'Alexandria_800ExtraBold' } as const;
const text = { 400: 'ReadexPro_400Regular', 500: 'ReadexPro_500Medium', 600: 'ReadexPro_600SemiBold' } as const;
export const nativeFonts = { display, text, ar: text, en: text } as const;

type TextWeight = keyof typeof text;

/** Role -> size / line-height (px) / weight / family. Arabic-friendly leading (≥1.35 headings, ≥1.6 text). */
export const type = {
  display: { size: 48, lineHeight: 60, weight: 800, family: 'display' },
  h1: { size: 32, lineHeight: 44, weight: 700, family: 'display' },
  h2: { size: 24, lineHeight: 34, weight: 700, family: 'display' },
  h3: { size: 18, lineHeight: 28, weight: 600, family: 'text' },
  body: { size: 16, lineHeight: 27, weight: 400, family: 'text' },
  bodySmall: { size: 14, lineHeight: 23, weight: 400, family: 'text' },
  nav: { size: 15, lineHeight: 22, weight: 500, family: 'text' },
  button: { size: 15, lineHeight: 22, weight: 500, family: 'text' },
  label: { size: 14, lineHeight: 20, weight: 500, family: 'text' },
  caption: { size: 13, lineHeight: 20, weight: 400, family: 'text' },
  meta: { size: 12, lineHeight: 18, weight: 400, family: 'text' }, // minimum UI size
} as const;

const ARABIC = /[؀-ۿݐ-ݿࢠ-ࣿﭐ-﷿ﹰ-﻿]/;
const LATIN = /[A-Za-zÀ-ɏ]/;

export type Script = 'ar' | 'en';

/** Script of the first strong character (same rule browsers use for dir="auto"). */
export function detectScript(text: string, fallback: Script = 'ar'): Script {
  for (const ch of text) {
    if (ARABIC.test(ch)) return 'ar';
    if (LATIN.test(ch)) return 'en';
  }
  return fallback;
}

/** Splits mixed text into runs (direction handling in native text views). Neutral chars join the current run. */
export function segmentByScript(text: string, fallback: Script = 'ar'): { text: string; script: Script }[] {
  const runs: { text: string; script: Script }[] = [];
  let current: Script | null = null;
  let buf = '';
  for (const ch of text) {
    const s: Script | null = ARABIC.test(ch) ? 'ar' : LATIN.test(ch) ? 'en' : null;
    if (s && current && s !== current) { runs.push({ text: buf, script: current }); buf = ''; }
    if (s) current = s;
    buf += ch;
  }
  if (buf) runs.push({ text: buf, script: current ?? fallback });
  return runs;
}

/** Native text font for a weight (Readex Pro covers both scripts). */
export function nativeFontFor(_text: string, weight: TextWeight = 400): string {
  return text[weight];
}
export function nativeDisplayFont(weight: 700 | 800 = 700): string { return display[weight]; }
