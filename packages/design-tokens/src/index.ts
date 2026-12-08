/** WAHAJ | وهج — single source of truth for design tokens (web + mobile). Approved palette 2026-12-08. */
export const palette = {
  burgundy: '#6B0F2B', // primary — sidebar, primary buttons, active states (~10%)
  white: '#FFFFFF', // primary surface (~70%)
  gray50: '#F7F7F7', // secondary background (~15%)
  gray200: '#E5E5E5', // borders and dividers
  text: '#171717', // primary text (~4%)
  textMuted: '#737373', // secondary text
  gold: '#FFBD24', // accent, used sparingly (~1%) — logo sparkle, verification highlight
} as const;

/** Semantic colours kept only for status (never decorative). */
export const semantic = {
  danger: '#B42318', dangerBg: '#FEF3F2',
  warning: '#B54708', warningBg: '#FFFAEB',
  success: '#067647', successBg: '#ECFDF3',
  verified: '#6B0F2B', // verification badge uses brand burgundy + gold icon
} as const;

export const color = {
  bg: palette.white, bgSubtle: palette.gray50, border: palette.gray200,
  text: palette.text, textMuted: palette.textMuted,
  primary: palette.burgundy, onPrimary: palette.white,
  primaryTint: 'rgba(107, 15, 43, 0.08)', // selected filters
  sidebarActive: 'rgba(255, 255, 255, 0.14)', // active nav item on burgundy
  focusRing: palette.burgundy, accent: palette.gold, ...semantic,
} as const;

export * from './typography';

export const space = { 0: 0, 1: 4, 2: 8, 3: 12, 4: 16, 5: 20, 6: 24, 8: 32, 10: 40, 12: 48, 16: 64 } as const;
export const radius = { sm: 6, md: 10, lg: 16, full: 9999 } as const; // restrained: no oversized pills on containers
export const shadow = { none: 'none', sm: '0 1px 2px rgba(23,23,23,0.06)', overlay: '0 8px 24px rgba(23,23,23,0.12)', hard: '3px 3px 0 #001D3E', hardSm: '2px 2px 0 #001D3E' } as const; // WAHAJ Bold (2026-12-09); mirror x in RTL
export const navy = '#001D3E'; // PRIMARY since 2026-12-09 (logo navy): buttons, text, borders, shadows. Burgundy is secondary.
export const tint = { burgundy: '#F4E7EC', gold: '#FFF1CC', cream: '#FCF8F5' } as const;
export const border = { bold: '2px solid #001D3E' } as const;
export const breakpoint = { sm: 390, md: 768, lg: 1024, xl: 1280, '2xl': 1440, '3xl': 1920 } as const;
export const masonry = { columns: { base: 2, md: 3, lg: 4, xl: 5, '3xl': 6 }, gap: 16 } as const;
export const motion = { fast: 120, base: 200, easing: 'cubic-bezier(0.2, 0, 0, 1)' } as const;
export const touchTarget = 44;
