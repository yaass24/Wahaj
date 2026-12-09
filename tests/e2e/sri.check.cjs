// Verifies the vendored supabase-js loads with its Subresource Integrity hash intact (no mocks) on both pages.
const { chromium } = require('/opt/npm-tools/node_modules/playwright');
const http = require('http'), fs = require('fs'), path = require('path'); const root = path.join(__dirname, '../../site');
const srv = http.createServer((q, r) => { let u = q.url.split('?')[0]; if (u === '/') u = '/index.html'; const f = path.join(root, u);
  if (!f.startsWith(root) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', /\.html$/.test(f) ? 'text/html; charset=utf-8' : /\.js$/.test(f) ? 'text/javascript' : 'application/octet-stream'); r.end(fs.readFileSync(f)); }).listen(8792, async () => {
  const b = await chromium.launch(); let bad = 0;
  for (const pg of ['/', '/app.html']) { const p = await b.newPage(); const logs = []; p.on('console', m => logs.push(m.text()));
    await p.route(/supabase\.co|jsdelivr|cloudflare|google/, r => r.abort()); await p.goto('http://localhost:8792' + pg); await p.waitForTimeout(800);
    const ok = await p.evaluate(() => !!(window.supabase && window.supabase.createClient)); const sri = logs.filter(l => /integrity/i.test(l));
    console.log(`${ok && !sri.length ? 'PASS' : 'FAIL'} ${pg} supabase-js loaded with SRI${sri.length ? ' — ' + sri[0] : ''}`); if (!ok || sri.length) bad++; await p.close(); }
  // tamper check: a modified file must be blocked by the browser
  const p = await b.newPage(); await p.route(/\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: 'window.supabase={tampered:true}' }));
  await p.route(/supabase\.co|jsdelivr|cloudflare|google/, r => r.abort()); await p.goto('http://localhost:8792/app.html'); await p.waitForTimeout(500);
  const blocked = await p.evaluate(() => !window.supabase); console.log(`${blocked ? 'PASS' : 'FAIL'} tampered vendor file is blocked by SRI`); if (!blocked) bad++;
  await b.close(); srv.close(); process.exit(bad ? 1 : 0); });
