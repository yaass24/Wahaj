#!/usr/bin/env bash
# One command for all local security checks. DB tests need a Postgres superuser (run via `su postgres` locally; CI provides one).
set -euo pipefail
echo "== secret scan";       bash scripts/check-secrets.sh
echo "== unit";              tsx --test tests/*.test.ts 2>&1 | grep -E "^# (pass|fail)"
echo "== i18n ar/en";        node scripts/check-i18n.mjs | tail -1
echo "== inline scripts";    ! grep -nE "<script>|<script [^>]*>[^<]+</script>| on(click|load|error)=" site/*.html && echo "none"
echo "== RLS / authorization"; bash tests/db/run.sh | tee /tmp/rls.log | tail -1; grep -q "ALL RLS TESTS PASSED" /tmp/rls.log
if node -e "require('/opt/npm-tools/node_modules/playwright')" 2>/dev/null; then
  echo "== browser (mocked backend)"; node tests/e2e/app.mock.cjs | grep -c PASS; CAPTCHA=1 node tests/e2e/app.mock.cjs | grep -c PASS
  echo "== SRI (vendored scripts)"; node tests/e2e/sri.check.cjs
  echo "== QA crawler"; node tests/e2e/qa.crawl.cjs | tail -2
  echo "== QA crawler (signed-in routes)"; node tests/e2e/qa.app.crawl.cjs | tail -2
else echo "== browser tests: SKIPPED (playwright not installed)"; fi
