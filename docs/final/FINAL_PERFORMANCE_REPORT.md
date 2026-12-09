# Final performance report (measured sizes, 2026-12-10)
No Lighthouse scores are reported (tool unavailable here); numbers below are measured file sizes.

| Asset | Raw | gzip -9 |
|---|---|---|
| `app.js` (whole SPA, no framework) | 242 KB | 62 KB |
| `vendor/supabase-js.umd.js` 2.120.0 | 223 KB | 57 KB |
| `app.html` (inline CSS) | 27 KB | 7 KB |
| `index.html` (incl. inline logo) | 64 KB | 23 KB |
| `landing.js` | 8 KB | 4 KB |
| Fonts (WOFF2, unicode-range: only needed subsets download) | 772 KB on disk / 43 files | per-page ≈ 2–4 files |

Practices in place: no build step or framework runtime; images re-encoded client-side (≤2560 px, WebP/JPEG ≤4.8 MB; avatars 512 px; covers ≤950 KB); `loading="lazy"` on feed images; feeds paginated (24/page, 60 caps on lists, RPC row caps ≤100/200); signed URLs batched (`createSignedUrls`); realtime channels torn down on navigation (`stopLive`); service worker caches only the shell; vendor assets cached 1 h with revalidation.
Recommended next: split `app.js` per route (dynamic `import()`), long-cache hashed asset names, measure on real devices with Lighthouse/WebPageTest.
