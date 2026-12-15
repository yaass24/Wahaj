# WAHAJ design system (web) — 2026-12-15

Brand rules: `docs/BRAND_GUIDELINES.md`. Values: `packages/design-tokens/src/index.ts` (web + native) mirrored in `site/wahaj.css`. Never hardcode colours in components.

## Files
| File | Scope |
|---|---|
| `site/vendor/fonts/fonts.css` | Alexandria + Readex Pro @font-face (generated) |
| `site/wahaj.css` | Tokens (light/dark), base, shared components |
| `site/app.css` | App shell and screens (`app.html`) |
| `site/home.css` | Homepage |
| `site/pages.css` | Legal, help, error pages |

## Tokens
- **Colour roles:** `--bg` off-white, `--surface` white, `--surface-2` sand-soft, `--surface-sand`, `--text`/`--text-2`/`--text-3`, `--line`/`--line-strong`/`--field`, `--primary` navy, `--accent` burgundy, `--accent-tint`, `--nav-bg`, semantic `--wj-success|warning|error|info(-bg)`.
- **Dark theme:** automatic via `prefers-color-scheme`; force with `html[data-theme=dark|light]`.
- **Type:** `--font-display` (Alexandria 700/800), `--font-text` (Readex Pro 400/500/600); fluid `--fs-display|h1|h2`, `--fs-h3|body|small|meta`; `--lh-text:1.7`, `--lh-head:1.35`.
- **Space:** 4px base `--s-1…--s-20`. **Radius:** `--r-xs 4 · sm 8 · md 10 · lg 14 · xl 20 · pill` (pills only for chips/actions).
- **Elevation:** none by default; `--shadow-pop` (menus, toasts, quick-save), `--shadow-modal`. Borders are 1px hairlines.
- **Focus:** 2px navy outline + 4px halo. **Motion:** 120/200ms, `cubic-bezier(.2,0,0,1)`; all motion disabled for reduced-motion.
- **Breakpoints:** 390 · 768 · 1024 (sidebar layout) · 1280 · 1440 · 1920. **Touch target:** 44px.

## Components (class → states)
- Buttons `.btn` (secondary), `.btn.p` (navy primary), `.btn.a` (burgundy), `.btn.q` (quiet), `.btn.danger`; hover, active, `:disabled`, `[aria-busy]`, focus.
- Fields `label.f > input|select|textarea`, `.hint`, `.err` (icon + text), `[aria-invalid]`, disabled. Choices `.seg`, `.seg3`, `.check`.
- Chips/filters `.chip`, `.chip.v|[aria-pressed=true]`; tags `.badge`; verification `.vst-*` (icon + word).
- Banners `.banner` (info), `.bad`, `.ok`, `.warn`; `.toast`; `.netb` offline; `.annb` announcement.
- Loading `.spinner`, skeletons `.sk-b/.sk-l`; empty `.empty` (+ `.empty-acts`).
- Navigation: mobile `.tabbar/.tab` (burgundy active indicator), desktop burgundy sidebar (≥1024px) with sand active bar; `.ptabs` underline tabs; `.topbar` back/title.
- Artwork: `.wgrid` masonry (2→6 columns, ratios preserved), `.wcard/.wimg`, `.qsave`, detail `.wdet` (≤78vh), `.wacts/.act`, Spark `.act.spark` (`.on`, `.pop`).
- Profiles: `.coverwrap`, `.profile-head`, `.stats`, `.pacts`, templates `.tpl-minimal|creative|professional`, skill journey `.jr-*`.
- Lists `.prow/.crow/.nrow/.arow`, messages `.thread/.msg/.composer`, admin `.stiles/.trc/.alist`.

## Rules
Hairlines over shadows; no gradients, glass, textures or decorative shapes. Artwork carries the colour. RTL is default; use logical properties (`inset-inline`, `margin-inline`), mirror directional icons only (`.backb`, `.sendb`). WCAG 2.2 AA contrast is enforced by `tests/tokens.test.ts`.
