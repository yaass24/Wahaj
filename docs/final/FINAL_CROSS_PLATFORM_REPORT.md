# Cross-platform report (2026-12-10)
| Platform | Status | Notes |
|---|---|---|
| Responsive website (320–1440 px+) | Implemented, tested (crawls) | Desktop ≥1024 px: website layout with side navigation; phones: app shell with bottom tab bar |
| PWA (installable) | Implemented | manifest + service worker (shell only, no private data cached) |
| Native iOS (Expo/React Native) | **BLOCKED** | environment cannot install packages; no macOS/Xcode; Apple Developer membership + Sign in with Apple configuration required |
| Native Android | **BLOCKED** | same; Google Play currently reachable only via a Trusted Web Activity of the PWA (guide: `docs/compliance/GOOGLE_PLAY_GUIDE.md`) — a TWA is a wrapper, so it does **not** satisfy the "native app" requirement |
| Shared backend | Ready | every rule lives in Postgres (RLS, triggers, RPCs), so future native clients inherit identical authorization, messaging, notifications and privacy |
| Web ↔ mobile sync | NOT TESTED | requires native apps |
