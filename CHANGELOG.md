# Changelog
## 2026-12-16 (official contact email)
- Terms, privacy, community guidelines, support, child safety and account deletion pages now list the official address Wahaj@wahaj.pro (as a mail link) instead of the owner's personal email.
## 2026-12-16 (device polish)
- Opportunities list: the company name comes first and the details line wraps on phones instead of being cut off.
- Titles in another language (an Arabic title on the English page, or the reverse) now line up with the page.
- Admin panel: the side menu starts at 1200px; between 1024 and 1199px the sections stay as tabs so the content keeps its width.
## 2026-12-16 (Other talent type)
- Talent types gain «أخرى / Other», always listed last, for talents and hobbies that fit no category.
- Talent types are now listed in their set order (admin «position»), not alphabetically by the English name.
- Needs `supabase/patches/2026-12-16-other-category.sql` on production (one row of reference data).
## 2026-12-16 (admin panel redesign)
- Admin panel on laptops (≥1024px): a side menu with an icon per section and live counts for open reports, skill verifications and company verifications, beside the content. Phones keep the scrolling tabs, now with icons and counts.
- Overview: waiting queues come first as number cards (open reports highlighted in burgundy when there are any), then the 30-day trends, platform figures and security events. Each section shows its own heading.
- Presentation only: same data, permissions, RPCs and strings; no database change.
## 2026-12-15 (design QA)
- File pickers are now in the page language (native control showed English in Arabic UI).
- Profile action buttons line up (stray top margin on the second button in each row).
- Company profile no longer shows its name twice; the name is the page heading.
## 2026-12-15 (home slide transitions)
- Ornaments lighter still: back to the earlier 8-point star shapes at low strength; empty hero tiles use calm geometric shapes (arc, sun, quarter circle) in brand colours.
- Homepage moves section to section like slides: soft scroll snapping, full-height intro and How it works, sections rise in as they arrive. Off for reduced motion; content stays visible without JS.
## 2026-12-15 (calmer ornaments)
- Restraint pass: ornaments cut back for a formal look. Header band is a thin solid burgundy line; patterns removed from navigation, auth panel, How it works, join, footer and covers; hero tiles are solid brand colours with one quiet medallion; heading dividers are smaller and softer.
## 2026-12-15 (hero ornament panels)
- Night mode accent is now the logo gold #F2A300 instead of light pink (8.8:1 on the night background); burgundy stays for fills and navigation.
- Hero mosaic without works now shows gypsum ornament panels instead of blank sand tiles; removed the half-hidden rosette behind the mosaic and the extra lattice behind the hero.
## 2026-12-15 (Al-Ahsa ornaments)
- Ornaments redrawn in an Al-Ahsa gypsum style: triangle bands, petal-arch bands, four-leaf tile lattice and medallions, flower dividers.
## 2026-12-15 (ornaments)
- Brought back decorative warmth (زخارف): geometric Arabic ornament layer in the brand palette (8-point star lattice, burgundy/sand border strip under headers and around bands, rosettes, heading dividers, gold star accents from the logo), lattice on the burgundy nav and auth panel, illustrated empty states, CSS-only scroll reveal (off for reduced motion). Decorative only, hidden in forced-colors.
## 2026-12-15 — profile designer (branch `feat/profile-designer`)
- «صمّم ملفك»: 6 ready templates + tone, header, works layout, section order/visibility, featured work, live phone/desktop preview.
- Wide laptop layout for public talent profiles; covers now load (missing SELECT grant fixed in 0026).
## 2026-12-15 (later)
- Light theme by default with a day/night toggle; stronger burgundy (mobile tab bar, auth panel, How it works, active filters).
- Logo star restored to its original gold/yellow in all logo, icon and PWA assets (lettering stays navy).
## 2026-12-15 — branch `redesign/wahaj-identity` (not merged)
- New official identity: navy logo, burgundy navigation, sand secondary surfaces, off-white/white workspace. Orange JAMRA / art identity / WAHAJ Bold deprecated and removed.
- Alexandria + Readex Pro (self-hosted); IBM Plex and Talheen removed.
- Central design system: `site/wahaj.css` (light/dark tokens + components), `app.css`, `home.css`, `pages.css`; design-tokens package updated for web and native.
- Logo, favicons, PWA icons (+ maskable), social preview recoloured/created from the approved navy logo.
- Homepage rebuilt: compact intro with statement, real-artwork mosaic, category filter, masonry feed, talent, opportunities.
- Desktop burgundy sidebar; mobile tab bar; all app screens, auth, legal and error pages restyled.
- «وهّج / Spark» replaces the heart: spark icon, burgundy active state, counts, labels, guest prompt (same `work_likes` records).
- Emoji removed from UI components; accessibility fixes (skip link, field contrast 3:1, focus halo, alert icons, 44px targets).
## [RC] 2026-12-10 — branch `release/final` (not merged)
- Two-step verification (TOTP); admin permissions require MFA in the database.
- Video, audio and PDF works with signature/size validation, real upload progress and cancel; reposts; suspended-account screen; company onboarding prompt.
- Admin: live platform statistics, security events, category management.
- Final documentation set in `docs/final/`.
## 2026-12-09 (production)
- Security hardening (vendored supabase-js with SRI, self-hosted fonts, can_message fix, quotas, headers), desktop website layout, feed fallback.
- Blueprint batches: interactions, verification, companies/opportunities, admin portal, profile details, drafts, reviews, notifications preferences.
