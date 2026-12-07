// Copies official WOFF2 files from installed @fontsource packages into packages/design-tokens/fonts.
// Run after `pnpm install`: node scripts/sync-fonts.mjs
import { copyFileSync, mkdirSync, existsSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
const require = createRequire(join(process.cwd(), 'packages/design-tokens/package.json'));
const out = 'packages/design-tokens/fonts';
mkdirSync(out, { recursive: true });
const sets = [['@fontsource/ibm-plex-sans-arabic', 'ibm-plex-sans-arabic-arabic'], ['@fontsource/ibm-plex-sans', 'ibm-plex-sans-latin']];
let missing = 0;
for (const [pkg, prefix] of sets) {
  const dir = join(dirname(require.resolve(`${pkg}/package.json`)), 'files');
  for (const w of [400, 500, 600, 700]) {
    const f = `${prefix}-${w}-normal.woff2`;
    if (existsSync(join(dir, f))) copyFileSync(join(dir, f), join(out, f)); else { console.error('missing', f); missing++; }
  }
}
process.exit(missing ? 1 : 0);
