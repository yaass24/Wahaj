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
- **Type:** IBM Plex Sans Arabic (ar), IBM Plex Sans (en). Scale: display 40, h1 28, h2 22, h3 18, body 16, label 14, caption 13, meta 12.

## Logo

- Use the approved handwritten wordmark only. The crayon texture stays inside the logo; the gold sparkle is preserved.
- Use the white variant on the burgundy sidebar and the dark variant on white.
- `assets/branding/logo-reference-crop.png` is a **reference crop** from the palette sheet, not a production asset. The **owner must supply original vector files** for the dark and white variants. Until then, the UI shows a plain text wordmark marked as temporary.

## Forbidden

Gradients, glassmorphism, neon, heavy shadows, paper textures, pastel or rainbow palettes, multicoloured category cards, decorative illustrations, SaaS-dashboard KPI walls.
