# Accessibility report — WCAG 2.2 AA (2026-12-10)
Automated on every crawl view (264 signed-in + public pages, ar/en, 320–1280 px): no horizontal overflow (1.4.10), every control has an accessible name (4.1.2), targets ≥44 px (2.5.8 exceeds 24 px), correct `lang`/`dir` (3.1.1), no JS errors.
Implemented: labels on all inputs (no placeholder-only fields), `aria-live` main region, `role=alert/status` for errors/success, `aria-pressed` on toggles, `aria-current` on tabs, focus-visible outlines, `prefers-reduced-motion` respected, text contrast navy #001D3E on white ≈ 16:1, muted #737373 ≈ 4.7:1.
NOT TESTED: manual screen-reader passes (VoiceOver, TalkBack, NVDA), keyboard-only full journeys beyond automated focus, color-contrast audit of every tint combination.
