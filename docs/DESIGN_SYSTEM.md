# WAHAJ Design System

Approved 2026-12-08. The clean burgundy and neutral palette **replaces** the earlier multi-colour palette (cobalt, burnt orange, sage, sand, navy). Those colours must not appear anywhere in the UI.

Source of truth: `packages/design-tokens/src/index.ts` (CSS: `tokens.css`, Tailwind: `tailwind-preset.ts`). Mobile imports the same TS module.

## Palette

| Token | Hex | Use | Share |
|---|---|---|---|
| burgundy | #6B0F2B | Desktop sidebar, primary buttons, active tabs/nav/interactions, focus ring | ~10% |
| white | #FFFFFF | Main background, cards | ~70% |
| gray50 | #F7F7F7 | Secondary surfaces, inputs | ~15% |
| gray200 | #E5E5E5 | Borders, dividers (thin, only where needed) | — |
| text | #171717 | Primary text | ~4% |
| textMuted | #737373 | Secondary text | — |
| gold | #FFBD24 | Logo sparkle, verification highlight only | ~1% |

Semantic status colours (danger, warning, success) are kept for states only, never decoration.

## Contrast rules (tested in `tests/tokens.test.ts`)

- Text #171717 on white: AA ✓. White on burgundy: AA ✓. Muted #737373 on white: AA ✓.
- Muted #737373 on #F7F7F7 is about 4.4:1, which is **below AA for body text**. On gray surfaces, use #171717 for secondary text, or keep muted text at 18px+.
- Gold is never used for text on white.

## Components

- **Sidebar (desktop):** burgundy, white outline icons and labels, active item `rgba(255,255,255,0.14)`. Right side in Arabic (RTL), left in English (LTR). No gradients or patterns.
- **Mobile bottom nav:** white bar, gray icons, burgundy active item.
- **Buttons:** primary is burgundy with white text. Secondary is white with a #E5E5E5 border. Tertiary is text or icon only.
- **Tabs:** active tab uses burgundy text plus a 2px underline. **Filters:** selected uses a burgundy tint `rgba(107,15,43,0.08)` with burgundy text.
- **Inputs:** white or #F7F7F7, #E5E5E5 border, burgundy focus ring.
- **Feed cards:** masonry layout, media dominant, transparent card, minimal metadata, monochrome icons, burgundy for liked/saved/active. No coloured frames and no filters on user media.
- **Categories:** neutral components (Lucide icon + label on white/gray). No colour per category.
- **Icons:** Lucide outline only.
- **Radius:** sm 6, md 10, lg 16. **Shadows:** none / sm / overlay only.

## Typography (approved 2026-12-08)

Source: `packages/design-tokens/src/typography.ts`. Only two UI families are allowed: **IBM Plex Sans Arabic** (Arabic) and **IBM Plex Sans** (English).

| Role | Weight | Size / line height |
|---|---|---|
| Main headings (display, h1) | 700 | 36/48, 28/40 |
| Section headings (h2, h3) | 600 | 22/32, 18/28 |
| Navigation, buttons, labels | 500 | 15/22, 15/20, 14/20 |
| Regular text | 400 | body 16/26, small 14/22, caption 13/20, meta 12/18 (minimum) |

- **Web, self-hosted WOFF2:** `fonts.css` defines one family, `Wahaj Sans`, with `unicode-range`. Arabic characters load IBM Plex Sans Arabic and Latin characters load IBM Plex Sans, so mixed text such as "مصممة UI/UX" renders correctly with no markup. Files come from the `@fontsource` packages (SIL OFL); run `node scripts/sync-fonts.mjs` after install. No Google Fonts CDN is used at runtime.
- **Native (iOS/Android):** load `@expo-google-fonts/ibm-plex-sans-arabic` and `@expo-google-fonts/ibm-plex-sans` with `expo-font`. Use `nativeFontFor(text, weight)` for single-script strings and `segmentByScript(text)` to render mixed text as nested `<Text>` runs.
- **Direction:** set `dir` from the UI locale. For user-generated content use `dir="auto"`, because `detectScript` follows the same first-strong-character rule.
- **Applies everywhere:** customer, company and admin interfaces, and the profile builder. Users cannot pick fonts in the profile builder.
- **Logo:** an image asset (`assets/branding/wahaj-logo-dark.png`, `wahaj-logo-white.png`). It is never re-typeset in the UI font.

## Logo

- Use the approved handwritten wordmark only. The crayon texture stays inside the logo; the gold sparkle is preserved.
- Use the white variant on the burgundy sidebar and the dark variant on white.
- `assets/branding/wahaj-logo-dark.png` is the owner-supplied logo (transparent PNG, 2172×724).
- `wahaj-logo-white.png` is derived from it by turning the navy strokes white while keeping the gold sparkle and orange mark untouched. **The owner should confirm this white variant.** An SVG master is still recommended for crisp scaling.

## Forbidden

Gradients, glassmorphism, neon, heavy shadows, paper textures, pastel or rainbow palettes, multicoloured category cards, decorative illustrations, SaaS-dashboard KPI walls.

## WAHAJ Bold (2026-12-09)
Neo-brutalist structure in the WAHAJ palette: 2px navy (#001D3E) borders, hard offset shadows (`shadow.hard`, mirrored in RTL), pill segmented tabs, bordered stat boxes (burgundy tint / gold tint / white), cream page background. See DECISION_LOG 2026-12-09.

## Typography rule (owner, 2026-12-13)
Two roles, no exceptions:
- **Display: Talheen** (Regular, at least 22px). Used only for the single title of each screen (the page title, the sign-in or sign-up title, the static page h1) and for the landing page's display headings (hero, section headings, «هل أنت…», join band, sign-in art panel title).
- **Text: IBM Plex Sans Arabic / IBM Plex Sans** for everything else: body, buttons, navigation, tabs, labels, inputs, in-page h2/h3, cards, numbers and all English.
- Display titles carry the coloured-pencil texture and the orange underline (page titles). Never use Talheen in UI controls or running text.
