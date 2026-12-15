/** WAHAJ | وهج — single source of truth for design tokens (web + iOS + Android). Identity approved 2026-12-15.
 *  Navy logo · burgundy identity · clean white workspace. The previous orange "JAMRA" direction is deprecated. */
export const palette = {
  navy: '#0B1F3B', // logo, primary buttons, headings, professional elements
  burgundy: '#6B0F2B', // navigation, brand accents, active states, Spark interaction
  sand: '#E8DCC6', // secondary surfaces, selected creative sections
  offWhite: '#F8F7F4', // page background
  white: '#FFFFFF', // artwork cards, content areas, workspaces
} as const;

/** Functional neutrals derived from the palette (text and lines — never decorative). */
export const neutral = {
  ink: '#0B1F3B', ink2: '#4A5568', ink3: '#5F6B7A',
  line: '#E4E0D8', lineStrong: '#C9C2B4', field: '#8C94A1',
  sandSoft: '#F2ECE1', burgundyTint: '#F5ECEF', burgundyDeep: '#550B22', navyDeep: '#06132A',
} as const;

/** Semantic colours: status only. */
export const semantic = {
  success: '#1D6B45', successBg: '#EAF4EE',
  warning: '#7A5200', warningBg: '#FBF3E0',
  danger: '#B42318', dangerBg: '#FDF0EF',
  info: '#0B1F3B', infoBg: '#EEF1F5',
} as const;

export const color = {
  bg: palette.offWhite, surface: palette.white, surfaceSand: palette.sand, surface2: neutral.sandSoft,
  text: neutral.ink, textMuted: neutral.ink2, textSubtle: neutral.ink3,
  border: neutral.line, borderStrong: neutral.lineStrong, field: neutral.field,
  primary: palette.navy, onPrimary: palette.white,
  accent: palette.burgundy, onAccent: palette.white, accentTint: neutral.burgundyTint,
  navBg: palette.burgundy, navFg: palette.white, spark: palette.burgundy,
  focusRing: palette.navy, ...semantic,
} as const;

/** Dark theme roles (web prefers-color-scheme + native appearance). */
export const colorDark = {
  bg: '#0A1424', surface: '#0F1D33', surface2: '#14243D', text: '#F3F1EC', textMuted: '#C3CAD5', textSubtle: '#A3ADBB',
  border: '#21324D', field: '#6F7E96', primary: '#F3F1EC', onPrimary: palette.navy, accent: '#F2A300', onAccent: palette.navy,
  accentTint: '#2A1520', navBg: palette.burgundy, navFg: palette.white,
} as const;

export * from './typography';

export const space = { 0: 0, 1: 4, 2: 8, 3: 12, 4: 16, 5: 20, 6: 24, 8: 32, 10: 40, 12: 48, 16: 64, 20: 80 } as const;
export const radius = { xs: 4, sm: 8, md: 10, lg: 14, xl: 20, full: 9999 } as const; // pills only for chips/actions
export const shadow = { none: 'none', pop: '0 1px 2px rgba(11,31,59,0.06), 0 8px 24px rgba(11,31,59,0.10)', modal: '0 24px 64px rgba(11,31,59,0.22)' } as const; // floating layers only
export const border = { hairline: `1px solid ${neutral.line}`, field: `1px solid ${neutral.field}` } as const;
export const breakpoint = { sm: 390, md: 768, lg: 1024, xl: 1280, '2xl': 1440, '3xl': 1920 } as const;
export const masonry = { columns: { base: 2, md: 3, lg: 4, xl: 5, '3xl': 6 }, gap: { base: 12, md: 16, lg: 20 } } as const;
export const motion = { fast: 120, base: 200, easing: 'cubic-bezier(0.2, 0, 0, 1)', spark: 320 } as const;
export const focus = { width: 2, offset: 2, color: palette.navy, halo: palette.white } as const;
export const touchTarget = 44;
