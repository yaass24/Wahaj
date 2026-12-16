# Decision Log

| Date | Decision | Status |
|---|---|---|
| 2026-12-08 | Repository was empty (README only); full monorepo initialized. | Done |
| 2026-12-08 | Visual identity: clean burgundy and neutral palette replaces the original multi-colour palette (owner instruction). Category colour accents removed from the schema. | Approved by owner |
| 2026-12-08 | Muted text #737373 fails AA on #F7F7F7; rule: no muted body text on gray surfaces. | Technical, needs owner awareness |
| 2026-12-08 | Business days exclude Fri/Sat (GCC); public holidays not modelled in the MVP. | Provisional |
| 2026-12-08 | Taxonomy is limited to two category levels plus skills. | Done |
| 2026-12-08 | Skills are soft-archived to keep verification and audit history. | Done |
| 2026-12-08 | Email stays only in auth.users; optional location and links are in separate rows with an `is_public` flag so RLS can hide them. | Done |
| — | Recommendations use the same request → accept workflow as reviews (provisional, section 28). | Awaiting owner confirmation |
| — | Next.js on Cloudflare via OpenNext (`@opennextjs/cloudflare`); to be verified against current Cloudflare docs at install time. | Planned |
| 2026-12-08 | Google sign-in via Supabase Auth (owner request). OAuth signups are created unconfirmed and gated until 18+ confirmation in onboarding (migration 0004). Needs Google OAuth client ID/secret in Supabase. | Implemented in DB · Tested |
| 2026-12-08 | Art direction: editorial portfolio style (laptop) + cover-photo profile (mobile), white theme. Preview: docs/design/wahaj-design-preview.html. | Awaiting owner approval |
| 2026-12-08 | Owner's HCI framework adopted as standing guideline (docs/HCI_GUIDELINES.md). Expert review of preview fixed: 36px icon buttons → 44px (Fitts), hover-only creator captions now always visible on touch devices (visibility/universal usability). | Done |

## 2026-12-08 — Store-readiness pack
- Added community guidelines, child-safety (CSAE) and support pages (drafts, need legal review).
- Moderation panel at `/app.html?admin=1` + migration 0011. Language toggle is a globe icon at the end of the header (owner feedback).
- Google Play via PWABuilder TWA (`docs/compliance/GOOGLE_PLAY_GUIDE.md`). `assetlinks.json` deliberately not published until the real signing SHA-256 exists (a placeholder would be invalid).

## 2026-12-08 — Home page is a Pinterest-style feed
- Owner request: first page shows posts, not a marketing/login page. `/` is now a masonry feed of real public works (images + text works), infinite scroll (24 per page), loading/empty/error states, ar/en.
- Removed generated sample artworks with invented creator names (store rule: no fake content). Empty feed invites the first post.
- Header: logo, Log in (visible on mobile), Join, language icon at the end; signed-in users see ＋ Add work and their avatar.

## 2026-12-09 — Visual identity: "WAHAJ Bold" (owner-approved change)
- Owner shared neo-brutalist references and asked to apply the style "with our colours". Supersedes parts of the 2026-12-08 identity: **heavy shadows and coloured cards are now allowed** in this specific form.
- Structure: 2px #171717 borders, hard offset shadow (3px, mirrored in RTL), pill segmented tabs, bordered stat boxes, press-down button feedback.
- Palette: burgundy #6B0F2B primary + **navy #001D3E (the logo's navy) for text, borders and shadows** — owner: "وهج عنابي وكحلي". Lifts the earlier no-navy rule; new light tints derived from it — burgundy tint #F4E7EC, gold tint #FFF1CC, page cream #FCF8F5. No cobalt/orange/sage/navy, no gradients.
- Fixed: toasts were hidden behind the bottom tab bar.
- Follow-up (owner): **navy #001D3E is now the primary colour** (buttons, primary actions, text, borders) and **burgundy #6B0F2B is secondary** (badges, active tab, avatars, hero accent, join band). Logo unchanged (navy + gold), so the UI now matches it. Recolouring the logo to burgundy was the alternative; not done because the logo is a protected asset.
- Refinement (owner-approved 2026-12-09): Bold theme lightened — form fields 1.5px light border, no shadow until focus; app frame and header thinner, no frame shadow; hard shadow kept for buttons, cards and works.
- Back button on every screen: login, signup, reset, onboarding, terms, public profile/work (signed out → home), error states, and all static pages (returns to the previous WAHAJ page, otherwise home).
- Mobile home (≤860px) opens straight on the works feed (hero hidden); signed-in users see the feed only at every width, with a 'Show more' button (owner 2026-12-09).
- Work images: kept at up to 2560px (was 1600) with high-quality WebP/JPEG, stepping down only to fit the 5 MB bucket limit; phone feeds show one column so images keep their real size (owner 2026-12-09).
- One home (owner 2026-12-09): signed-in users opening / go straight to /app.html (feed + bottom tab bar); / is the visitors' page. App logo → /app.html when signed in; logging out returns to /.
- 2026-12-09 (owner): website (≥1024px) gets its own layout — full-width header, side navigation, wide content card, 4–5 column works grid; phones/PWA keep the app shell with bottom tab bar.
- 2026-12-13: Fix — works→profiles embeds named explicitly (profiles!works_owner_id_fkey): junction tables from 0013 (likes/bookmarks/reposts) made PostgREST embedding ambiguous (PGRST201), breaking feeds. Image renditions (thumb ≤900px + full ≤2560px, step-down resampling), cached signed URLs, append-only infinite feed with skeletons, quick save on cards, progressive detail image, 'More like this'. Desktop header: search + primary Add work; side nav without +.
- 2026-12-13 (owner): Visitor home redesigned as an artistic collage ('نبي موقع يبين ارتست'), inspired by a studio site the owner shared. Palette taken from the logo: navy, gold sparkle, the logo's orange flick #E8641B (newly allowed as an accent, since it is in the logo), burgundy, tints and a warm paper #F6EEE4. Hand-drawn SVG shapes, torn-paper edges, highlighted words, an 'هل أنت…؟' accordion and a 'how it works' band. Logo unchanged. All copy describes real features; no testimonials (none exist yet). Phones still open on posts, with no hero.
- 2026-12-13 (owner): "نمط الرئيسية نعتمده لكل المشروع". The artistic home style becomes the project-wide identity. Shared `site/art.css` adds the logo palette (navy, gold, orange flick #E8641B, burgundy, tints, paper #F6EEE4) and coloured-pencil page titles: same IBM Plex font, hatched fill and an SVG grain filter, with a lighter filter for small titles so they stay legible. It also adds an orange hand-drawn underline under page titles and doodles in empty states. Body text stays IBM Plex. On laptops the sign-in, sign-up and reset pages now have two panels (navy art panel + form); phones show the form only. Content pages are capped at 880px on desktop for readable line length.
- 2026-12-13 (owner): Proposed the Talheen handwritten font (etharee.com, commercial). `site/talheen.css` is prepared but not linked. It needs the owner to buy a web licence that allows self-hosting. The repo is public, so the licence must also allow the font files to sit in a public repo; otherwise the repo must go private or the fonts must be hosted elsewhere.
- 2026-12-13 (owner): Talheen (owner-supplied file, v0.100, Regular only) is now the site font for Arabic text, served self-hosted as WOFF and TTF via `site/talheen.css` with an Arabic unicode-range. Latin, form fields and LTR data stay IBM Plex. Added screen transitions (View Transitions API plus an enter animation on route change) and scroll reveal (CSS scroll-driven animations). Both are off for reduced-motion users. The desktop website now fills the screen.
- 2026-12-13 (owner: "لازم تحدد استخدامك للخط"): fixed type rule. Talheen is the display font only (one title per screen plus the landing display headings, at least 22px, Regular). IBM Plex is the text font for everything else. Documented in DESIGN_SYSTEM.md.
- 2026-12-13: Skill journey (WAHAJ differentiator). The work editor links a work to the owner's skills via the existing `work_skills` table (existing RLS: owner-only insert/delete). Profiles show a timeline per skill, oldest to newest; public profiles show public, published works only. No DB change.
- 2026-12-13 (owner: "نبي جودة رفع الصور"): Upload quality raised. Encoding tries quality 0.95 first (was 0.92). Wide-gamut (Display P3) canvases keep phone photo colours. Feed thumbnails are now 1280px at quality 0.88 (were 900px at 0.82), so they stay sharp on 3x phones in a single column. Re-encoding is kept on purpose: it strips EXIF and GPS for privacy. Measured: a 4032x3024 photo becomes a 2560x1920 WebP of about 410KB plus a thumbnail of about 197KB.
- 2026-12-13 (owner: "حط أعلى حد واضح"): Full images now keep up to 4096px, the largest size that fits the 5MB bucket limit (ladder 4096/3200/2560/2048/1600; quality 0.95, then 0.9, then 0.85).
- 2026-12-13 (owner: "نبي يختار نوع الموهبة قائمة منسدلة عشان يساعد الناس بالبحث"): Migration 0024 adds `profiles.talent_category_id`, an active category chosen from a dropdown when editing the profile. The column is public, only the owner can update it, and a guard trigger rejects inactive categories. `search_people(q, max_rows, category)` can list people by talent type alone. Explore → People has a talent-type filter, and profiles show a talent chip that links to that filter. The UI keeps working before the patch is applied. Patch: supabase/patches/2026-12-13-talent-type.sql.
- 2026-12-13 (owner: complete the admin side, plus a demo button): Migration 0025 `admin_complete`.
  - Admin tabs for works (list/filter/hide/restore) and opportunities (list with application counts; remove/restore).
  - 30-day trend charts (inline SVG, no library).
  - Platform settings: announcement banner, maintenance mode (admins bypass), and feature switches for sign-ups, messaging, opportunities and uploads. The switches are enforced by DB triggers, not only in the UI. New permission `settings.manage` (super_admin only).
  - All admin actions are audited. Admin "reason" uses an inline form, not a browser dialog.
  - Demo mode (`site/demo.js`): the login page has «جرّب وهج بدون حساب» buttons (as talent or as a company). They swap in an in-browser fake client with sample data; nothing reaches the real database. An orange banner and an exit button make the state obvious. The talent demo includes admin access so the panel can be shown. This is not fake public content: only the viewer sees it, in their own tab.

## 2026-12-15 — Official identity redesign (owner request)
- Palette navy #0B1F3B / burgundy #6B0F2B / sand #E8DCC6 / off-white #F8F7F4 / white; fonts Alexandria + Readex Pro. Supersedes 2026-12-08, 2026-12-09 (WAHAJ Bold) and 2026-12-13 (art identity, Talheen) decisions.
- Logo kept (approved shape), recoloured fully navy (orange flick and gold star become navy); white variant for dark.
- Like interaction renamed «وهّج / Spark»; database table `work_likes` unchanged, so all engagement records are preserved.
- Dark theme follows the OS setting (no new settings UI added).

## 2026-12-15 — Talents design their own profile (owner: «ابي الشخص يصمم بروفايله بنفسه ويكون فيه تمبلتس»)
- New screen «صمّم ملفك / Design your profile» (`/app.html?design=1`, from My profile and Edit profile). Six ready templates (Classic, Gallery, Résumé, Story, Studio, Quiet), then the talent changes: colour tone (burgundy / navy / sand — official palette only), header (beside photo, centred, two columns, colour band), works layout (masonry, square grid, list, large showcase), section order and visibility (arrow buttons, keyboard accessible; works always shown), a featured work and the numbers row. Live preview with phone/desktop sizes; nothing is public until «حفظ ونشر».
- Explored and rejected: a free drag-and-drop block canvas (hard to keep accessible, moderatable and on-brand) and colour-only skins (not real self-design). Chosen: structured composer of enumerated choices.
- Migration 0026 (additive): `profiles.profile_design jsonb`, CHECK-validated by `profile_design_valid()` (enumerated values only, ≤1 KB, no free text/URLs/CSS). Owner-only update via existing RLS; public read like the rest of the profile (BR-03).
- Fix: `cover_key` and `profile_template` (0019/0020) had no SELECT grant, so covers and the old 4 templates never loaded. 0026 grants them. Old templates map to the new ones (minimal→Quiet, creative→Gallery, professional→Résumé).
- Desktop (owner: «لابتوب غير جوال»): individual public profiles now use a wide portfolio composition on laptops (up to 1280px; identity and numbers side by side, two-column sections, 4-column works) instead of a narrow phone column; the duplicated name in the top bar is visually hidden. Phones unchanged in structure. Layout uses container queries so the designer preview matches.
- Company profiles keep their existing layout.

## 2026-12-16 — Admin panel redesign (owner request: «نبي قسم ادارة … يعتمد رسمي»)
- The existing admin portal (`/app.html?admin=1`) keeps its tabs, permissions and RPCs; only its layout changes. Approved design reference: the «لوحة إدارة وهج» design canvas.
- Laptops: an in-page side menu (white card, burgundy active state with an inline-start bar) next to the app's own burgundy sidebar, rather than a second burgundy sidebar. Phones: the same menu as scrolling tabs.
- Queue counts in the menu come from `admin_platform_stats` (already used by the overview); a failed call simply hides the counts.
- Overview order: queues → 30-day trends → platform figures → security events, so pending work is seen first.

## 2026-12-16 — «أخرى / Other» talent type (owner: «والهوايات مادري مواهب نحط اخرى»)
- One new category row `other` (position 999) so anyone whose talent or hobby fits no category can still pick a type. Migration 0027 is data only.
- Category lists now follow `position` (then English name), so «Other» stays last in Arabic and English and admins control the order.

## 2026-12-16 — Official contact email (owner)
- Wahaj@wahaj.pro is the public contact for support, appeals, privacy, child safety and account deletion. The owner's personal address no longer appears anywhere in the site or docs.
