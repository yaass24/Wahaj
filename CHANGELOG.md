# Changelog
## [RC] 2026-12-10 — branch `release/final` (not merged)
- Two-step verification (TOTP); admin permissions require MFA in the database.
- Video, audio and PDF works with signature/size validation, real upload progress and cancel; reposts; suspended-account screen; company onboarding prompt.
- Admin: live platform statistics, security events, category management.
- Final documentation set in `docs/final/`.
## 2026-12-09 (production)
- Security hardening (vendored supabase-js with SRI, self-hosted fonts, can_message fix, quotas, headers), desktop website layout, feed fallback.
- Blueprint batches: interactions, verification, companies/opportunities, admin portal, profile details, drafts, reviews, notifications preferences.
