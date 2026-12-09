# Known limitations (release candidate 2026-12-10)
| # | Limitation | Affected requirements | Exact remaining action | Owner |
|---|---|---|---|---|
| 1 | Native iOS/Android apps not built | Platforms §4, store §16, cross-platform tests | New environment with package installs + macOS/Xcode; Apple Developer ($99/yr) + Google Play ($25) accounts; then build the Expo app against the existing backend | Owner + dev |
| 2 | Sign in with Apple | iOS store rule | Apple Developer account + Supabase Apple provider | Owner |
| 3 | Live integration not tested from here | §18 "actual authenticated accounts" | Run FINAL_RELEASE_CHECKLIST smoke tests on production with two real accounts | Owner |
| 4 | Server-side CAPTCHA off | Spam/automation | Supabase → Auth → Bot protection → Turnstile secret | Owner |
| 5 | Edge Function `login-username` deployment unconfirmed | Username login | `supabase functions deploy login-username --no-verify-jwt` | Owner |
| 6 | Legal texts are drafts; no operator identity | Legal §17, PDPL | Provide legal entity, address, support email, retention periods; legal review | Owner |
| 7 | Backups / restore not verified; no alerting | Ops §13 | Check Supabase plan backups (PITR), test a restore, configure alerts | Owner |
| 8 | Video posters / transcoding not provided; PDFs open in a new tab | Media §6 | Optional: server-side processing | — |
| 9 | Screenshot/download prevention is not possible on the web | Media §6 | None (documented honestly; private bucket + signed URLs only) | — |
