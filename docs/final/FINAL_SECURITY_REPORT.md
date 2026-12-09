# Final security report (2026-12-10)
Base audit: [`SECURITY_AUDIT_REPORT.md`](../../SECURITY_AUDIT_REPORT.md) (OWASP Top 10:2025, ASVS L2 selection, API Top 10). No claim of complete security or certification.

## Added in the final release candidate
| Control | Implementation | Evidence |
|---|---|---|
| Admin MFA (ASVS V2.8 / V4) | TOTP via Supabase Auth MFA; sign-in challenge; **every admin permission requires JWT `aal2` in the database** (`session_is_mfa`, setting `security_settings.require_admin_mfa`, default on) | DB: aal1 admin denied, aal2 allowed; e2e: enroll, wrong code, verify, sign-in challenge |
| Upload validation | MIME allowlist + size (video 25 MB, audio 15 MB, PDF 10 MB) + file-signature check in client; bucket MIME/size allowlist server-side; owner-folder path regex in DB; private bucket + 1 h signed URLs; orphan cleanup on failed save; files removed on work delete | DB: bad extension / other folder rejected; e2e: fake MP4 + oversized PDF rejected |
| Reposts | visibility + block + own-work + quota guards | DB tests |
| Security monitoring | `admin_security_events` (counts only, no PII), `admin_platform_stats`, append-only audit log | DB: non-admin gets null |
| CSP | added `media-src` for the project host only | config |

## Open items (owner)
Server-side CAPTCHA (Supabase Auth), backup/restore verification, alerting, moving `pg_trgm`/`citext` out of `public`, SHA-pinning GitHub Actions. **PDPL:** privacy policy is a draft; operator identity, DPO/contact, retention periods and cross-border transfer statement (Supabase region) must be confirmed by the owner — not invented here.
