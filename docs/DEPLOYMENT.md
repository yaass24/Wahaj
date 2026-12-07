# Deployment — Cloudflare

## Current: static preview on Cloudflare Workers (auto-deploy from GitHub)
`wrangler.jsonc` serves `./site` (design preview + 404 page, security headers in `site/_headers`). Free plan, no paid services.

One-time owner setup:
1. Cloudflare dashboard → **Workers & Pages** → **Create** → **Import a repository** (connect GitHub, select `yaass24/Wahaj`).
2. Production branch: `main`. Build command: *(empty)*. Deploy command: `npx wrangler deploy`.
3. Deploy. Cloudflare gives a `wahaj.<account>.workers.dev` URL.

After that, every push to `main` redeploys automatically. Pull requests get preview builds.

Rollback: Workers & Pages → wahaj → Deployments → pick a previous version → Rollback.

## Later: full app
When `apps/web` (Next.js) exists, switch to the OpenNext Cloudflare adapter (`@opennextjs/cloudflare`), add R2 bindings and secrets (`wrangler secret put`), and keep `site/` only as a fallback.
