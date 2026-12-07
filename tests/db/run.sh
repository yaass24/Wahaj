#!/usr/bin/env bash
# Applies the auth shim + all migrations to a throwaway local Postgres database.
set -euo pipefail
DB=${DB:-wahaj_test}
dropdb --if-exists "$DB"; createdb "$DB"
for f in tests/db/supabase_shim.sql supabase/migrations/*.sql; do psql -q -v ON_ERROR_STOP=1 -d "$DB" -f "$f"; done
echo "migrations OK"
psql -q -v ON_ERROR_STOP=1 -d "$DB" -f tests/db/rls_test.sql 2>&1 | grep -E "PASS|FAIL|ERROR|ALL"
