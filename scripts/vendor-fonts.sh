#!/usr/bin/env bash
# Vendors IBM Plex Sans Arabic + IBM Plex Sans (exact versions, from the npm registry; npm verifies sha512 integrity)
# into site/vendor/fonts, rewrites the stylesheet links in site/*.html and removes jsDelivr from the CSP.
set -euo pipefail
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
out=site/vendor/fonts; rm -rf "$out"; mkdir -p "$out"; : > "$out/VERSIONS"
for pkg in ibm-plex-sans-arabic ibm-plex-sans; do
  ver=$(npm view "@fontsource/$pkg" version); [[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad version $ver"; exit 1; }
  ( cd "$tmp" && npm pack "@fontsource/$pkg@$ver" --silent >/dev/null && mkdir -p "$pkg" && tar xzf "fontsource-$pkg-$ver.tgz" -C "$pkg" )
  mkdir -p "$out/$pkg/files"
  for w in 400 500 600 700; do
    css="$tmp/$pkg/package/$w.css"; [ -f "$css" ] || continue
    # keep only woff2 sources; copy every referenced woff2 file
    sed -E 's#, url\(\./files/[^)]*\.woff\) format\(.woff.\)##g' "$css" > "$out/$pkg/$w.css"
    grep -oE '\./files/[^)]+\.woff2' "$out/$pkg/$w.css" | sort -u | while read -r f; do cp "$tmp/$pkg/package/${f#./}" "$out/$pkg/files/"; done
  done
  cp "$tmp/$pkg/package/LICENSE" "$out/$pkg/LICENSE" 2>/dev/null || true
  echo "@fontsource/$pkg=$ver $(npm view "@fontsource/$pkg@$ver" dist.integrity)" >> "$out/VERSIONS"
done
for f in site/*.html; do sed -i -E 's#https://cdn\.jsdelivr\.net/npm/@fontsource/([a-z-]+)@[0-9.]+/([0-9]+)\.css#/vendor/fonts/\1/\2.css#g' "$f"; done
sed -i -E "s# https://cdn\.jsdelivr\.net( https://accounts.google.com/gsi/style)#\1#; s#font-src https://cdn\.jsdelivr\.net#font-src 'self'#" site/_headers
! grep -n "cdn.jsdelivr.net" site/*.html site/_headers || { echo "jsDelivr references remain"; exit 1; }
echo "vendored fonts:"; cat "$out/VERSIONS"
