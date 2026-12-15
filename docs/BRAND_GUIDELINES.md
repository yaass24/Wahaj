# WAHAJ | وهج — Brand guidelines (official, 2026-12-15)

**لكل موهبة وهج · Every talent has a spark.** "Spark" means the potential inside every talent: recognition and inspiration, not a flame.

> **Deprecated:** the orange "JAMRA" direction, the 2026-12-13 "art identity" (pencil titles, orange flick, collage shapes, paper texture), the "WAHAJ Bold" neo-brutalist borders/offset shadows, and the Talheen / IBM Plex fonts. Do not reintroduce them.

## Personality
Professional without rigidity · creative without chaos · confident, warm, simple, memorable. Artwork supplies the colour; the interface stays quiet.

## Logo
- Approved shape and hand-lettered Arabic wordmark only. Lettering and the small mark above it are navy #0B1F3B (white on dark); **the star stays gold/yellow as in the original logo** (owner 2026-12-15). Masters: `assets/branding/wahaj-logo-navy.png` (primary) and `wahaj-logo-white.png` (on dark).
- Web: `site/logo-navy.png`, `site/logo-white.png`. Icons: `site/icon-512.png`, `icon-maskable-512.png`, `favicon-32/192.png`, `apple-touch-icon.png`. Social: `site/og-image.png`.
- Never retype as text, recolour (other than navy/white), stretch, add effects or put on busy artwork. Clear space ≥ the height of the star on every side. Minimum height 24px.

## Colour
| Role | Hex | Use |
|---|---|---|
| Deep Navy | `#0B1F3B` | Logo, primary buttons, headings, text |
| Burgundy | `#6B0F2B` | Navigation (desktop sidebar), accents, active states, the Spark interaction |
| Sand Beige | `#E8DCC6` | Secondary surfaces, creative bands (How it works, auth panel) |
| Off-White | `#F8F7F4` | Page background |
| White | `#FFFFFF` | Artwork cards, content areas, workspaces |

Functional neutrals (text #4A5568/#5F6B7A, lines #E4E0D8, field border #8C94A1) and semantic status colours (success #1D6B45, warning #7A5200, error #B42318) are not brand colours. No new decorative colours without approval. Mostly light; dark surfaces only where needed (dark theme follows the system).

## Typography
- **Alexandria 700/800** — headlines, section titles, display.
- **Readex Pro 400/500/600** — body, navigation, forms, buttons, labels.
- Self-hosted WOFF2 (`site/vendor/fonts`, `scripts/vendor-fonts.sh`). No letter-spacing on Arabic; body line-height 1.7; no faux bold.

## Signature interaction — وهّج / Spark
Four-point spark (the star from the logo). Inactive: outline, neutral. Active: filled, burgundy pill, white mark. 320ms scale micro-interaction (off with reduced motion). Always shows the count and an accessible label. Guests see a sign-up prompt. No flames, orange, glow or bursts.

## Voice
Confident, encouraging, professional, approachable. Arabic first and natural (not translated); English is a full parallel. No emojis in interface components, few exclamation marks.

## Ornament (زخارف)
Style: original motifs inspired by Al-Ahsa gypsum (جص أحسائي) ornament: sawtooth triangle bands, petal arches with four-petal flowers, framed four-leaf tiles, four-leaf medallions. Drawn from scratch, not copied from any pack.
Geometric Arabic motifs drawn in brand colours only: 8-point khatam star, star lattice (sand on burgundy, faint burgundy on light), burgundy border strip with sand stars, rosette, line-star-line heading divider. Gold #F2A300 (logo star) is for small star accents only. Ornaments are decorative pseudo-elements/backgrounds, never carry meaning, never sit behind body text at more than 16% strength, and are hidden in forced-colors. Tokens: `--orn-*` in `site/wahaj.css`.
- Night mode: accent text, links and dividers use the logo gold #F2A300 (never a lightened pink); burgundy stays for filled surfaces and navigation.
- Restraint (owner 2026-12-15): ornament is an accent, not a texture. At most one quiet medallion per screen plus soft heading dividers; no patterned backgrounds on navigation, panels or bands.
