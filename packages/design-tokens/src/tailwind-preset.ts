import { palette, semantic, radius, breakpoint } from './index';
const px = (o: Record<string, number>) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, `${v}px`]));
export default {
  theme: {
    screens: px(breakpoint),
    colors: {
      transparent: 'transparent', current: 'currentColor',
      burgundy: palette.burgundy, white: palette.white, gold: palette.gold,
      gray: { 50: palette.gray50, 200: palette.gray200, 500: palette.textMuted, 900: palette.text },
      primary: { DEFAULT: palette.burgundy, tint: 'rgba(107, 15, 43, 0.08)' },
      danger: semantic.danger, warning: semantic.warning, success: semantic.success,
    },
    borderRadius: { none: '0', ...px(radius) },
    fontFamily: { sans: ['Wahaj Sans', 'IBM Plex Sans Arabic', 'IBM Plex Sans', 'system-ui', 'sans-serif'] },
    fontWeight: { normal: '400', medium: '500', semibold: '600', bold: '700' },
  },
};
