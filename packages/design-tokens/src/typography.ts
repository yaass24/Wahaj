/**
 * Official WAHAJ typography (approved 2026-12-08).
 * Arabic: IBM Plex Sans Arabic · English: IBM Plex Sans. No other UI font families.
 * The handwritten logo is an image asset and is never set in these fonts.
 */
export const fontWeight = { regular: 400, medium: 500, semibold: 600, bold: 700 } as const;

/** Web: one family name; @font-face unicode-range picks Arabic vs Latin files per character. */
export const fontFamilyWeb = "'Wahaj Sans', 'IBM Plex Sans Arabic', 'IBM Plex Sans', system-ui, sans-serif";

/** Native: font names registered via expo-font (@expo-google-fonts packages). */
export const nativeFonts = {
  ar: { 400: 'IBMPlexSansArabic_400Regular', 500: 'IBMPlexSansArabic_500Medium', 600: 'IBMPlexSansArabic_600SemiBold', 700: 'IBMPlexSansArabic_700Bold' },
  en: { 400: 'IBMPlexSans_400Regular', 500: 'IBMPlexSans_500Medium', 600: 'IBMPlexSans_600SemiBold', 700: 'IBMPlexSans_700Bold' },
} as const;

type Weight = keyof typeof nativeFonts.en;

/** Role -> size / line-height (px) / weight. Line heights ≥1.4 for Arabic readability. */
export const type = {
  display: { size: 36, lineHeight: 48, weight: 700 }, // main headings
  h1: { size: 28, lineHeight: 40, weight: 700 }, // main headings
  h2: { size: 22, lineHeight: 32, weight: 600 }, // section headings
  h3: { size: 18, lineHeight: 28, weight: 600 }, // section / card headings
  body: { size: 16, lineHeight: 26, weight: 400 },
  bodySmall: { size: 14, lineHeight: 22, weight: 400 },
  nav: { size: 15, lineHeight: 22, weight: 500 },
  button: { size: 15, lineHeight: 20, weight: 500 },
  label: { size: 14, lineHeight: 20, weight: 500 },
  caption: { size: 13, lineHeight: 20, weight: 400 },
  meta: { size: 12, lineHeight: 18, weight: 400 }, // minimum UI size
} as const satisfies Record<string, { size: number; lineHeight: number; weight: Weight }>;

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

/** Splits mixed text into runs so native apps can apply the correct family per run. Neutral chars join the current run. */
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

export function nativeFontFor(text: string, weight: Weight = 400, fallback: Script = 'ar'): string {
  return nativeFonts[detectScript(text, fallback)][weight];
}
