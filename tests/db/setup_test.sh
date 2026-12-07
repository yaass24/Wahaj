#!/usr/bin/env bash
set -euo pipefail
dropdb --if-exists wahaj_setup; createdb wahaj_setup
psql -q -v ON_ERROR_STOP=1 -d wahaj_setup -f tests/db/supabase_shim.sql
psql -q -v ON_ERROR_STOP=1 -d wahaj_setup -f supabase/setup.sql
psql -Atd wahaj_setup -c "select count(*) from public.skills"
