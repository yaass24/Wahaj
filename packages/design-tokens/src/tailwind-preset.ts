import { palette, neutral, semantic, radius, breakpoint } from './index';
const px = (o: Record<string, number>) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, `${v}px`]));
export default {
  theme: {
    screens: px(breakpoint),
    colors: {
      transparent: 'transparent', current: 'currentColor',
      navy: palette.navy, burgundy: { DEFAULT: palette.burgundy, tint: neutral.burgundyTint, deep: neutral.burgundyDeep },
      sand: { DEFAULT: palette.sand, soft: neutral.sandSoft }, offwhite: palette.offWhite, white: palette.white,
      ink: { DEFAULT: neutral.ink, 2: neutral.ink2, 3: neutral.ink3 }, line: { DEFAULT: neutral.line, strong: neutral.lineStrong },
      success: semantic.success, warning: semantic.warning, danger: semantic.danger,
    },
    borderRadius: { none: '0', ...px(radius) },
    fontFamily: { display: ['Alexandria', 'Readex Pro', 'system-ui', 'sans-serif'], sans: ['Readex Pro', 'system-ui', 'sans-serif'] },
    fontWeight: { normal: '400', medium: '500', semibold: '600', bold: '700', extrabold: '800' },
  },
};
