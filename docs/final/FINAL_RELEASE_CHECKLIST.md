# Release checklist (statuses: implementation ≠ testing ≠ release ≠ published)
## Before merge
- [x] Implementation of web features — DONE (branch `release/final`)
- [x] Automated tests — PASS (see FINAL_TEST_RESULTS)
- [ ] Owner runs `supabase/patches/2026-12-10-final.sql` (after `2026-12-09-ALL.sql` and `2026-12-09-security.sql`)
- [ ] **Before** running it: owner enables two-step verification (Settings → Two-step verification) on the admin account, because admin rights then require it
- [ ] Owner approves merge to `main` (auto-deploys)
## After deploy (smoke test, two real accounts A and B)
- [ ] Sign up B, confirm email, onboarding, terms
- [ ] A posts image, text, link, video, audio and PDF works; drafts stay private
- [ ] B likes, comments, reposts, saves to a board; A receives notifications
- [ ] A and B exchange messages in real time; block stops messaging; report reaches admin
- [ ] Company account: profile → verification request → admin approves (with MFA) → publish opportunity → B applies → company updates status → B notified
- [ ] Admin dashboard numbers match reality; audit log records actions
- [ ] Delete test account B (re-auth) and confirm data removal
## Rollback
Revert the merge commit on `main`. DB migrations are additive; MFA enforcement can be relaxed with `update security_settings set require_admin_mfa = false;`.
## Store
- [ ] Not release-ready for App Store / Google Play native apps (KNOWN_LIMITATIONS #1–2)
