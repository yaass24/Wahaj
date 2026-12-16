# Defect Log — branch qa-audit (2026-12-08)

| ID | Screen | Severity | Defect | Fix | Regression test | Retest |
|---|---|---|---|---|---|---|
| D01 | Settings | High | No account deletion (store blocker) | `delete_my_account` (confirm word + re-auth ≤15 min + files removed first) + UI + public page | rls_test (6 checks) | FIXED AND RETESTED |
| D02 | Sign-up/onboarding | High | Terms acceptance not recorded | terms checkbox, `terms_version/terms_accepted_at`, `is_active_user` requires it, re-acceptance screen | rls_test + e2e | FIXED AND RETESTED |
| D03 | Blocking | High | Block had no reversal (no unblock) | `my_blocked_users()` + unblock in Settings | rls_test | FIXED AND RETESTED |
| D04 | Work details | High | Published work could not be edited | Edit work screen | rls_test (update RLS) | FIXED (UI NOT TESTED) |
| D05 | App header | High | No way back to landing/explore | logo → `/`, Explore tab | crawler | FIXED AND RETESTED |
| D06 | Home feed | Medium | "Load more" visible on empty feed (CSS overrode `hidden`) | `[hidden]{display:none!important}` | e2e | FIXED AND RETESTED |
| D07 | Navigation | Medium | Back lost feed scroll position | scroll memory on SPA navigation + popstate | — | FIXED (NOT TESTED) |
| D08 | Create/edit work | Medium | Leaving form lost input without warning | unsaved-changes guard (beforeunload + in-app links) | — | FIXED (NOT TESTED) |
| D09 | My profile | Low | Skill removal without confirmation | confirm dialog | — | FIXED |
| D10 | Landing nav | Low (a11y) | Nav links < 24px target (WCAG 2.2 2.5.8) | min-height 44px | crawler | FIXED AND RETESTED |
| D11 | Login | Medium | Username login would show "wrong password" when function not deployed | 404 → clear message | e2e | FIXED AND RETESTED |
| D12 | Notifications | High | Toasts rendered behind the bottom tab bar (invisible) | z-index + offset above tab bar | e2e screenshot | FIXED AND RETESTED |
| D13 | Explore | Medium | 4 tabs overflowed horizontally at 320–390px | scrollable tab strip | qa.app.crawl | FIXED AND RETESTED |
| D14 | Settings | Medium | Blocked list crashed when RPC returned no data | null-safe list | e2e | FIXED AND RETESTED |
| D15 | My profile | Low (a11y) | Works filter chips < 44px | min-height 44px | e2e target check | FIXED AND RETESTED |
| D16 | Work detail | Low (HCI) | Like/save/share placed under report/block | primary actions first | screenshot review | FIXED |
| D17 | Opportunities (phone) | Medium | Meta line cut off with «…», hiding the company name | company first, line wraps | screenshot review 320/390 | FIXED AND RETESTED |
| D18 | Lists (mixed language) | Low | Arabic title on the English page (or the reverse) aligned to the opposite side from its meta line | titles align with the page, keep their own reading order | screenshot review 1440 en | FIXED AND RETESTED |
| D19 | Admin (1024px) | Low | App sidebar + admin side menu left ~500px for content | admin side menu from 1200px; tabs below | screenshot review 1024 | FIXED AND RETESTED |
