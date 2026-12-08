// Smoke test of site/app.html with a mocked Supabase client (no network). Run: node tests/e2e/app.mock.cjs
const { chromium } = require('/opt/npm-tools/node_modules/playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../../site');
const mock = `window.__calls=[];const db={profiles:{id:'u1',username:'reem',display_name:'ريم',bio:null,headline:null,open_to_opportunities:false,account_type:'individual',age_confirmed_at:null}};const pub=()=>{const {age_confirmed_at,...r}=db.profiles;return r};
function q(table){const st={table};const api={select(){return api},eq(){return api},is(){return api},order(){return api},
 single(){return Promise.resolve({data:pub(),error:null})},maybeSingle(){return Promise.resolve({data:pub(),error:null})},
 update(p){__calls.push(['update',table,p]);if(table==='profiles')Object.assign(db.profiles,p);return {eq:()=>Promise.resolve({error:null})}},
 insert(p){__calls.push(['insert',table,p]);return Promise.resolve({error:null})},
 then(r){return Promise.resolve({data:table==='skills'?[{id:'s1',name_ar:'خط عربي',name_en:'Calligraphy'}]:[],error:null}).then(r)}};return api}
let cb=null,sess=null;window.supabase={createClient(){return{from:q,rpc(n,a){__calls.push(['rpc',n,a]);if(n==='confirm_age_and_account_type')db.profiles.age_confirmed_at='now';if(n==='get_my_account')return Promise.resolve({data:[{status:'active',age_confirmed_at:db.profiles.age_confirmed_at}],error:null});return Promise.resolve({error:null})},
 auth:{onAuthStateChange(f){cb=f},getSession(){return Promise.resolve({data:{session:sess}})},
 signInWithPassword(c){__calls.push(['login',c.email]);sess={user:{id:'u1'}};setTimeout(()=>cb('SIGNED_IN',sess));return Promise.resolve({error:null})},
 signInWithOAuth(o){__calls.push(['oauth',o.provider]);return Promise.resolve({error:null})},signUp(o){__calls.push(['signup',o.options.data]);return Promise.resolve({error:null})},
 signOut(){sess=null;cb('SIGNED_OUT',null);return Promise.resolve({})},resetPasswordForEmail(){return Promise.resolve({})},updateUser(){return Promise.resolve({})}}}}};`;
const srv = http.createServer((req, res) => {
  const u = req.url.split('?')[0];
  if (u === '/config.js') return res.end("window.WAHAJ_CONFIG={supabaseUrl:'https://test.supabase.co',supabaseAnonKey:'anon'}");
  const f = path.join(root, u === '/' ? 'index.html' : u);
  if (fs.existsSync(f)) { res.setHeader('content-type', f.endsWith('.html') ? 'text/html' : f.endsWith('.png') ? 'image/png' : 'text/javascript'); return res.end(fs.readFileSync(f)); }
  res.statusCode = 404; res.end();
}).listen(8787, async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 390, height: 844 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route(/cdn\.jsdelivr\.net\/npm\/@supabase/, r => r.fulfill({ contentType: 'text/javascript', body: mock }));
  await p.route(/cdn\.jsdelivr\.net\/npm\/@fontsource/, r => r.fulfill({ contentType: 'text/css', body: '' }));
  const ok = (c, m) => { if (!c) { console.log('FAIL', m); process.exitCode = 1; } else console.log('PASS', m); };
  await p.goto('http://localhost:8787/app.html'); await p.waitForSelector('#go');
  ok(await p.isVisible('text=أهلًا بك!'), 'login view renders in Arabic RTL');
  await p.click('#go'); ok(await p.isVisible('text=أدخل بريدًا صحيحًا.'), 'inline validation on empty email');
  await p.click('#toSignup'); await p.fill('#dn', 'ريم'); await p.fill('#un', 'Reem!'); await p.fill('#email', 'r@test.com'); await p.fill('#pw', 'longpassword');
  await p.click('#go'); ok(await p.isVisible('text=اسم المستخدم غير صالح.'), 'username validation');
  await p.fill('#un', 'reem'); await p.click('#go'); ok(await p.isVisible('text=يجب تأكيد العمر للمتابعة'), 'age confirmation required');
  await p.check('#age'); await p.click('#go'); await p.waitForSelector('text=أرسلنا رابط تأكيد');
  const su = (await p.evaluate(() => __calls)).find(c => c[0] === 'signup'); ok(su && su[1].age_confirmed === true && su[1].username === 'reem', 'signup sends age_confirmed + username');
  await p.fill('#email', 'r@test.com'); await p.fill('#pw', 'x'); await p.click('#go');
  await p.waitForSelector('text=خطوة أخيرة'); ok(true, 'unconfirmed account routed to onboarding');
  await p.check('#age'); await p.click('#go'); await p.waitForSelector('#edit');
  ok((await p.evaluate(() => __calls)).some(c => c[0] === 'rpc' && c[1] === 'confirm_age_and_account_type'), 'onboarding calls confirm_age RPC');
  await p.selectOption('#sk', 's1'); await p.click('#addb');
  ok((await p.evaluate(() => __calls)).some(c => c[0] === 'insert' && c[1] === 'user_skills'), 'add skill inserts user_skills');
  await p.click('#langBtn'); ok(await p.evaluate(() => document.documentElement.dir) === 'ltr' && await p.isVisible('text=Edit profile'), 'English LTR switch');
  const small = await p.evaluate(() => [...document.querySelectorAll('button,a.btn,input,select')].filter(e => e.offsetParent && e.getBoundingClientRect().height < 44 && e.type !== 'checkbox' && e.type !== 'radio').map(e => e.outerHTML.slice(0, 60)));
  ok(small.length === 0, 'touch targets >= 44px ' + JSON.stringify(small));
  await p.screenshot({ path: '/tmp/app-profile.png' });
  ok(errs.length === 0, 'no JS errors ' + JSON.stringify(errs));
  await b.close(); srv.close();
});
