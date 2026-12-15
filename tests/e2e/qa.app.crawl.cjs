// Signed-in QA crawl: every app route × account role × widths × ar/en (mocked Supabase client from app.mock.cjs).
// Checks: horizontal overflow, JS errors, unnamed controls, touch targets < 44px, raw i18n keys, exit path (back button or tab bar).
const { chromium } = require('/opt/npm-tools/node_modules/playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../../site');
const base = eval(fs.readFileSync(path.join(__dirname, 'app.mock.cjs'), 'utf8').match(/const mock = (`[\s\S]*?`);\n/)[1]);
const signed = base.replace("let cb=null,sess=null;", "let cb=null,sess={user:{id:'u1'}};").replace("age_confirmed_at:null}}", "age_confirmed_at:'now',terms_accepted_at:'now'}}")
  .replace("if(n==='work_stats')", "if(n==='has_admin_permission')return Promise.resolve({data:true,error:null});if(n==='work_stats')");
const roles = { individual: signed, company: signed.replace("account_type:'individual'", "account_type:'company'") };
const W = 'a0000000-0000-0000-0000-000000000009';
const routes = { individual: ['/app.html', '/app.html?f=following', '/app.html?explore=1', '/app.html?explore=1&k=works', '/app.html?cats=1', '/app.html?opps=1', '/app.html?messages=1', '/app.html?notifications=1', '/app.html?me=1', '/app.html?edit=1', '/app.html?details=1', '/app.html?verify=1', '/app.html?saved=1', '/app.html?apps=1', '/app.html?feedback=1', '/app.html?settings=1', '/app.html?new=1', `/app.html?w=${W}`, '/app.html?u=salman', '/app.html?followers=salman', '/app.html?admin=1', '/app.html?admin=1&tab=reports', '/app.html?admin=1&tab=verify', '/app.html?admin=1&tab=suggest', '/app.html?admin=1&tab=cats', '/app.html?reposts=salman', '/app.html?admin=1&tab=companies', '/app.html?admin=1&tab=users', '/app.html?admin=1&tab=audit'],
  company: ['/app.html?me=1', '/app.html?newopp=1', '/app.html?talent=1', '/app.html?candidates=1'] };
const widths = [320, 390, 768, 1280];
const srv = http.createServer((q, r) => { let u = q.url.split('?')[0]; if (u === '/config.js') return r.end("window.WAHAJ_CONFIG={supabaseUrl:'https://test.supabase.co',supabaseAnonKey:'a'}");
  const f = path.join(root, u); const ok = f.startsWith(root) && fs.existsSync(f) && fs.statSync(f).isFile(); r.statusCode = ok ? 200 : 404;
  r.setHeader('content-type', /\.html$/.test(f) ? 'text/html; charset=utf-8' : /\.js$/.test(f) ? 'text/javascript' : /\.css$/.test(f) ? 'text/css' : /\.woff2$/.test(f) ? 'font/woff2' : 'image/png'); r.end(ok ? (/\.html$/.test(f) ? fs.readFileSync(f).toString().replace(/ integrity="sha384-[^"]+"/g, '') : fs.readFileSync(f)) : ''); }).listen(8791, run);
async function run(){
  const b = await chromium.launch(); const issues = []; let checks = 0;
  for (const [role, list] of Object.entries(routes)) for (const rt of list) for (const lang of ['ar', 'en']) for (const w of widths) {
    const p = await b.newPage({ viewport: { width: w, height: 800 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.addInitScript(l => { try { localStorage.setItem('wj_lang', l); } catch {} }, lang);
    await p.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: roles[role] }));
    await p.route(/@fontsource|challenges\.cloudflare|accounts\.google/, r => r.fulfill({ contentType: 'text/css', body: '' }));
    await p.goto('http://localhost:8791' + rt); await p.waitForTimeout(700);
    const r = await p.evaluate(() => {
      const vis = el => { const s = getComputedStyle(el), b = el.getBoundingClientRect(); return s.display !== 'none' && s.visibility !== 'hidden' && b.width > 0 && b.height > 0; };
      const out = { overflow: document.documentElement.scrollWidth > innerWidth + 1, noName: [], small: [], rawKeys: [], exit: !!document.querySelector('.backb:not([hidden]), #tabbar:not([hidden])'), dir: document.documentElement.dir };
      document.querySelectorAll('#view a, #view button, #view input, #view select, #view textarea, #tabbar a').forEach(el => { if (!vis(el) || el.type === 'hidden' || el.type === 'file') return;
        const name = (el.getAttribute('aria-label') || el.textContent || el.value || el.getAttribute('placeholder') || (el.labels && el.labels[0] && el.labels[0].textContent) || '').trim();
        if (!name) out.noName.push(el.outerHTML.slice(0, 80));
        const bx = el.getBoundingClientRect(); const inline = el.tagName === 'A' && getComputedStyle(el).display === 'inline';
        if (!inline && !['checkbox', 'radio'].includes(el.type) && (bx.height < 44 || bx.width < 24)) out.small.push(el.outerHTML.slice(0, 80)); });
      const txt = document.querySelector('#view').innerText; out.rawKeys = (txt.match(/\b[a-z]+_[a-z_]+\b|\b(?:e|vs|ot|os|as|cs|fk|fn|pr|tpl|np|mf|st|la|adm|role|wk)_[A-Za-z_]+\b/g) || []).filter(k => !/^(wj_|https?)/.test(k));
      return out; });
    checks++; const tag = `${role} ${rt} ${lang} ${w}px`;
    if (r.overflow) issues.push(`OVERFLOW ${tag}`);
    if (errs.length) issues.push(`JS ${tag}: ${errs[0]}`);
    if (r.noName.length) issues.push(`NO-NAME ${tag}: ${r.noName[0]}`);
    if (r.small.length) issues.push(`TARGET<44 ${tag}: ${r.small[0]}`);
    if (r.rawKeys.length) issues.push(`RAW-KEY ${tag}: ${r.rawKeys.slice(0, 3).join(',')}`);
    if (!r.exit) issues.push(`NO-EXIT ${tag}`);
    if (r.dir !== (lang === 'ar' ? 'rtl' : 'ltr')) issues.push(`DIR ${tag}`);
    await p.close();
  }
  await b.close(); srv.close();
  const uniq = [...new Set(issues.map(i => i.replace(/ (ar|en) \d+px/, ' *')))];
  console.log(`${checks} checks`); console.log(issues.length ? uniq.slice(0, 60).join('\n') + `\n${issues.length} issue instances (${uniq.length} unique)` : 'NO ISSUES');
  process.exit(issues.length ? 1 : 0);
}
