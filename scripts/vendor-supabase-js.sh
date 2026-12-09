#!/usr/bin/env bash
# Vendors an exact supabase-js browser build from the official npm registry (npm verifies the
# registry sha512 integrity during `npm pack`), records version + checksum, and switches app.html
# from the CDN to the local copy. Usage: scripts/vendor-supabase-js.sh [exact-version]
set -euo pipefail
ver="${1:-$(npm view @supabase/supabase-js version)}"
[[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "exact semver required, got: $ver"; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
( cd "$tmp" && npm pack "@supabase/supabase-js@$ver" --silent >/dev/null && tar xzf supabase-supabase-js-"$ver".tgz )
src="$tmp/package/dist/umd/supabase.js"; [ -f "$src" ] || { echo "UMD build not found in package"; exit 1; }
mkdir -p site/vendor
cp "$src" site/vendor/supabase-js.umd.js
cp "$tmp/package/LICENSE" site/vendor/supabase-js.LICENSE 2>/dev/null || true
sri="sha384-$(openssl dgst -sha384 -binary site/vendor/supabase-js.umd.js | openssl base64 -A)"
integrity=$(npm view "@supabase/supabase-js@$ver" dist.integrity)
printf 'package=@supabase/supabase-js\nversion=%s\nnpm_integrity=%s\nfile_sha384=%s\n' "$ver" "$integrity" "$sri" > site/vendor/supabase-js.VERSION
for f in site/app.html site/index.html; do sed -i -E "s#<script src=\"https://cdn.jsdelivr.net/npm/@supabase/supabase-js@[^\"]*\"></script>#<script src=\"/vendor/supabase-js.umd.js\" integrity=\"$sri\"></script>#" "$f"; done
sed -i -E "s# https://cdn.jsdelivr.net( https://challenges)#\1#" site/_headers   # script-src no longer needs jsDelivr
echo "vendored supabase-js $ver ($sri)"
