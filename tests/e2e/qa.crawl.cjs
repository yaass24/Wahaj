// QA crawler (non-destructive): every static page × 8 widths × ar/en.
// Checks: horizontal overflow, JS errors, broken internal links, accessible names, image alt, WCAG 2.2 target size (24px min).
const { chromium } = require('/opt/npm-tools/node_modules/playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../../site');
const pages = ['/', '/app.html', '/privacy.html', '/terms.html', '/delete-account.html', '/404.html', '/does-not-exist'];
const widths = [320, 375, 390, 430, 768, 1024, 1280, 1440];
const srv = http.createServer((q, r) => { let u = decodeURIComponent(q.url.split('?')[0].split('#')[0]); if (u === '/') u = '/index.html';
  const f = path.join(root, u); const ok = f.startsWith(root) && fs.existsSync(f) && fs.statSync(f).isFile();
  r.statusCode = ok ? 200 : 404; r.setHeader('content-type', /\.html$|^\/does/.test(ok ? f : '.html') ? 'text/html; charset=utf-8' : /\.js$/.test(f) ? 'text/javascript' : /\.css$/.test(f) ? 'text/css' : /\.woff2$/.test(f) ? 'font/woff2' : 'image/png');
  { const ff = ok ? f : path.join(root, '404.html'); r.end(/\.html$/.test(ff) ? fs.readFileSync(ff).toString().replace(/ integrity="sha384-[^"]+"/g, '') : fs.readFileSync(ff)); } }).listen(8790, run);
async function run(){
  const b = await chromium.launch(); const issues = []; let checks = 0; const linkSet = new Set();
  for (const pg of pages) for (const lang of ['ar', 'en']) for (const w of widths) {
    const p = await b.newPage({ viewport: { width: w, height: 800 } }); const errs = [];
    p.on('pageerror', e => errs.push(e.message));
    await p.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: 'window.supabase={createClient(){return{auth:{onAuthStateChange(){},getSession(){return Promise.resolve({data:{session:null}})}},from(){const a={select(){return a},eq(){return a},not(){return a},order(){return a},limit(){return Promise.resolve({data:[]})}};return a},storage:{from(){return{createSignedUrls(){return Promise.resolve({data:[]})}}}}}}}' }));
    await p.route(/@fontsource|challenges\.cloudflare|accounts\.google/, r => r.fulfill({ contentType: 'text/css', body: '' }));
    await p.goto('http://localhost:8790' + pg); await p.waitForTimeout(250);
    if (lang === 'en') { const t = await p.$('#lang, #langBtn'); if (t) { await t.click(); await p.waitForTimeout(150); } }
    const r = await p.evaluate(() => {
      const vis = el => { const s = getComputedStyle(el), b = el.getBoundingClientRect(); return s.display !== 'none' && s.visibility !== 'hidden' && b.width > 0 && b.height > 0; };
      const out = { overflow: document.documentElement.scrollWidth > innerWidth + 1, noName: [], noAlt: [], small: [], links: [] };
      document.querySelectorAll('a,button,input,select,textarea').forEach(el => { if (!vis(el)) return;
        const name = (el.getAttribute('aria-label') || el.textContent || el.value || el.getAttribute('title') || (el.labels && el.labels[0] && el.labels[0].textContent) || el.querySelector('img[alt]')?.alt || '').trim();
        if (!name && el.type !== 'hidden') out.noName.push(el.outerHTML.slice(0, 70));
        const bx = el.getBoundingClientRect(); const inline = el.tagName === 'A' && getComputedStyle(el).display === 'inline';
        if (!inline && el.type !== 'checkbox' && el.type !== 'radio' && (bx.height < 24 || bx.width < 24)) out.small.push(el.outerHTML.slice(0, 70));
        if (el.tagName === 'A' && el.getAttribute('href') && el.getAttribute('href').startsWith('/')) out.links.push(el.getAttribute('href')); });
      document.querySelectorAll('img').forEach(i => { if (!i.hasAttribute('alt')) out.noAlt.push(i.outerHTML.slice(0, 70)); });
      out.dir = document.documentElement.dir; return out; });
    checks++;
    const tag = `${pg} ${lang} ${w}px`;
    if (r.overflow) issues.push(`OVERFLOW ${tag}`);
    if (errs.length) issues.push(`JS ${tag}: ${errs[0]}`);
    if (r.noName.length) issues.push(`NO-NAME ${tag}: ${r.noName[0]}`);
    if (r.noAlt.length) issues.push(`NO-ALT ${tag}: ${r.noAlt[0]}`);
    if (r.small.length) issues.push(`TARGET<24 ${tag}: ${r.small[0]}`);
    if (lang === 'en' && (pg === '/' || pg === '/app.html') && r.dir !== 'ltr') issues.push(`DIR ${tag}: expected ltr`);
    r.links.forEach(l => linkSet.add(l));
    await p.close();
  }
  for (const l of linkSet) { const u = l.split('#')[0].split('?')[0] || '/'; const res = await fetch('http://localhost:8790' + u); checks++; if (res.status !== 200) issues.push(`BROKEN-LINK ${l} → ${res.status}`); }
  const uniq = [...new Set(issues.map(i => i.replace(/ \d+px/, ' *px')))];
  console.log(`checks: ${checks}, pages: ${pages.length}, widths: ${widths.length}, internal links: ${linkSet.size}`);
  console.log(uniq.length ? uniq.join('\n') : 'NO ISSUES');
  await b.close(); srv.close(); process.exitCode = uniq.length ? 1 : 0;
}
