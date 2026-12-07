#!/usr/bin/env bash
# Fails if likely secrets are committed. Complements GitHub secret scanning.
set -euo pipefail
pattern='(sk_live_|service_role"|eyJhbGciOi[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC )?PRIVATE KEY|CLOUDFLARE_API_TOKEN=[A-Za-z0-9_-]{30,}|SUPABASE_SERVICE_ROLE_KEY=[A-Za-z0-9._-]{30,})'
if git ls-files | grep -E '(^|/)\.env($|\.)' | grep -v '\.env\.example$'; then echo "env file committed"; exit 1; fi
if git grep -nE "$pattern" -- . ':!scripts/check-secrets.sh'; then echo "possible secret found"; exit 1; fi
echo "secret scan clean"
