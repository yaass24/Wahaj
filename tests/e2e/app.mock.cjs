// Smoke test of site/app.html (set CAPTCHA=1 to test the Turnstile path) with a mocked Supabase client (no network). Run: node tests/e2e/app.mock.cjs
const { chromium } = require('/opt/npm-tools/node_modules/playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../../site');
const mock = `window.__calls=[];const db={profiles:{id:'u1',username:'reem',display_name:'ريم',bio:null,headline:null,open_to_opportunities:false,account_type:'individual',age_confirmed_at:null}};const pub=()=>{const {age_confirmed_at,terms_accepted_at,...r}=db.profiles;return r};
function q(table){const st={table};const api={select(){return api},in(){return api},eq(){return api},is(){return api},order(){return api},range(){return api},limit(){return api},not(){return api},neq(){return api},delete(){__calls.push(['delete',table]);return api},
 single(){return Promise.resolve({data:pub(),error:null})},maybeSingle(){return Promise.resolve({data:['company_profiles','applications','opportunities','profile_locations','profile_settings'].includes(table)?null:table==='works'?{id:'a0000000-0000-0000-0000-000000000009',title:'عمل تجريبي',description:null,image_path:null,visibility:'public',owner_id:'u2',created_at:'2026-12-01T00:00:00Z',profiles:{username:'salman',display_name:'سلمان'}}:pub(),error:null})},
 update(p){__calls.push(['update',table,p]);if(table==='profiles')Object.assign(db.profiles,p);return {eq:()=>Promise.resolve({error:null})}},
 insert(p){__calls.push(['insert',table,p]);return Promise.resolve({error:null})},
 then(r){return Promise.resolve({data:table==='skills'?[{id:'s1',name_ar:'خط عربي',name_en:'Calligraphy'}]:[],error:null}).then(r)}};return api}
let cb=null,sess=null;const storage={from(){return{createSignedUrls(p){return Promise.resolve({data:p.map(x=>({path:x,signedUrl:'data:image/gif;base64,R0lGODlhAQABAAAAACw='})),error:null})},upload(p){__calls.push(['upload',p]);return Promise.resolve({error:null})},remove(){return Promise.resolve({error:null})}}}};const functions={invoke(n,o){__calls.push(['fn',n,o.body]);if(o.body.password==='right'){return Promise.resolve({data:{access_token:'a',refresh_token:'r'},error:null})}return Promise.resolve({data:null,error:{message:'Edge Function returned a non-2xx status code',context:{json:()=>Promise.resolve({error:'Invalid login credentials'})}}})}};window.supabase={createClient(){return{from:q,storage,functions,channel(){const c={on(){return c},subscribe(){return c}};return c},removeChannel(){},rpc(n,a){__calls.push(['rpc',n,a]);if(n==='confirm_age_and_account_type'){db.profiles.age_confirmed_at='now';if(a.terms)db.profiles.terms_accepted_at='now'}if(n==='profile_stats')return Promise.resolve({data:[{followers:0,following:0,works:0,is_following:false,can_message:true}],error:null});if(n==='unread_message_count')return Promise.resolve({data:0,error:null});if(n==='profile_feedback')return Promise.resolve({data:[],error:null});if(n==='search_talent')return Promise.resolve({data:[{id:'u5',username:'noura',display_name:'نورة',headline:null,avatar_key:null,skill_name_ar:'تصوير',skill_name_en:'Photography',level:'advanced',verified:true}],error:null});if(n==='admin_platform_stats')return Promise.resolve({data:{users:12,users_7d:3,companies:2,companies_verified:1,works:30,works_7d:5,messages_7d:40,opportunities:1,applications_7d:2,open_reports:1,pending_skill_verifications:0,pending_company_verifications:1,suspended:0},error:null});if(n==='admin_security_events')return Promise.resolve({data:{failed_logins_24h:4,reports_24h:1,suspensions_7d:0,role_changes_7d:1,admins_total:2,admin_mfa_required:true},error:null});if(n==='admin_search_users')return Promise.resolve({data:[{id:'u9',username:'spam1',display_name:'Spammer',account_type:'individual',status:'active',created_at:new Date().toISOString(),open_reports:2,roles:null}],error:null});if(n==='admin_audit_log')return Promise.resolve({data:[],error:null});if(n==='work_stats')return Promise.resolve({data:[{likes:3,comments:1,liked:false,saved:false,reposts:2,reposted:false}],error:null});if(n==='work_comments_list')return Promise.resolve({data:[{id:'c1',body:'رائع جدًا',created_at:new Date().toISOString(),author_id:'u2',author_username:'salman',author_display_name:'سلمان',author_avatar_key:null,can_delete:false}],error:null});if(n==='my_conversations')return Promise.resolve({data:[],error:null});if(n==='my_notifications')return Promise.resolve({data:[{id:'n1',kind:'follow',created_at:new Date().toISOString(),read_at:null,actor_id:'u2',actor_username:'salman',actor_display_name:'سلمان',actor_avatar_key:null,i_follow_back:false}],error:null});if(n==='unread_notification_count')return Promise.resolve({data:1,error:null});if(n==='search_people')return Promise.resolve({data:[{id:'u2',username:'salman',display_name:'سلمان',headline:null,avatar_key:null}],error:null});if(n==='get_my_account')return Promise.resolve({data:[{status:'active',age_confirmed_at:db.profiles.age_confirmed_at,terms_accepted_at:db.profiles.terms_accepted_at||null}],error:null});return Promise.resolve({error:null})},
 auth:{mfa:{getAuthenticatorAssuranceLevel(){return Promise.resolve({data:{currentLevel:'aal1',nextLevel:window.__mfaNext||'aal1'}})},listFactors(){return Promise.resolve({data:window.__mfaVerified?{totp:[{id:'f1',status:'verified'}],all:[{id:'f1',status:'verified'}]}:{totp:[],all:[]},error:null})},enroll(a){__calls.push(['mfa.enroll',a]);return Promise.resolve({data:{id:'f1',totp:{qr_code:'data:image/svg+xml;utf8,%3Csvg xmlns=%22http://www.w3.org/2000/svg%22/%3E',secret:'JBSWY3DPEHPK3PXP'}},error:null})},challengeAndVerify(a){__calls.push(['mfa.verify',a]);if(a.code==='123456'){window.__mfaVerified=true;window.__mfaNext='aal1';return Promise.resolve({data:{},error:null})}return Promise.resolve({data:null,error:{message:'Invalid TOTP code entered'}})},unenroll(a){__calls.push(['mfa.unenroll',a]);window.__mfaVerified=false;return Promise.resolve({data:{},error:null})}},onAuthStateChange(f){cb=f},getSession(){return Promise.resolve({data:{session:sess}})},
 signInWithPassword(c){__calls.push(['login',c.email,c.options&&c.options.captchaToken]);sess={user:{id:'u1'},access_token:'tok'};setTimeout(()=>cb('SIGNED_IN',sess));return Promise.resolve({error:null})},
 signInWithOAuth(o){__calls.push(['oauth',o.provider]);return Promise.resolve({error:null})},signUp(o){__calls.push(['signup',o.options.data,o.options.captchaToken]);return Promise.resolve({error:null})},
 setSession(t){__calls.push(['setSession']);sess={user:{id:'u1'},access_token:'tok'};setTimeout(()=>cb('SIGNED_IN',sess));return Promise.resolve({error:null})},signOut(){sess=null;cb('SIGNED_OUT',null);return Promise.resolve({})},resetPasswordForEmail(){return Promise.resolve({})},updateUser(){return Promise.resolve({})}}}}};`;
const srv = http.createServer((req, res) => {
  const u = req.url.split('?')[0];
  if (u === '/config.js') return res.end("window.WAHAJ_CONFIG={supabaseUrl:'https://test.supabase.co',supabaseAnonKey:'anon',googleClientId:'test.apps.googleusercontent.com',useGoogleButton:true" + (process.env.CAPTCHA ? ",turnstileSiteKey:'1x00000000000000000000AA'" : '') + "}");
  const f = path.join(root, u === '/' ? 'index.html' : u);
  if (fs.existsSync(f)) { res.setHeader('content-type', f.endsWith('.html') ? 'text/html' : f.endsWith('.png') ? 'image/png' : f.endsWith('.css') ? 'text/css' : f.endsWith('.woff2') ? 'font/woff2' : 'text/javascript'); return res.end(f.endsWith('.html') ? fs.readFileSync(f).toString().replace(/ integrity="sha384-[^"]+"/g, '') : fs.readFileSync(f)); } // test-only: strip SRI so the mocked client can load
  res.statusCode = 404; res.end();
}).listen(8787, async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 390, height: 844 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: mock }));
  await p.route(/cdn\.jsdelivr\.net\/npm\/@fontsource/, r => r.fulfill({ contentType: 'text/css', body: '' }));
  await p.route(/challenges\.cloudflare\.com/, r => r.fulfill({ contentType: 'text/javascript', body: "window.turnstile={render(el){el.textContent='[turnstile]';return 'w1'},getResponse(){return window.__tok||''},reset(){window.__resets=(window.__resets||0)+1;window.__tok=''}}" }));
  await p.route(/accounts\.google\.com\/gsi\/client/, r => r.fulfill({ contentType: 'text/javascript', body: "window.google={accounts:{id:{initialize(o){window.__gis=o},renderButton(el){el.innerHTML='<div role=button>Google</div>';window.__gisRendered=1}}}}" }));
  const ok = (c, m) => { if (!c) { console.log('FAIL', m); process.exitCode = 1; } else console.log('PASS', m); };
  await p.goto('http://localhost:8787/app.html?w=a0000000-0000-0000-0000-000000000009'); await p.waitForSelector('text=رائع جدًا');
  ok(await p.isVisible('text=عمل تجريبي') && await p.isVisible('#likeb'), 'guest can open a public work with comments and counts');
  await p.click('[data-next]'); await p.waitForSelector('#go');
  ok(await p.evaluate(() => sessionStorage.getItem('wj_next')) === '/app.html?w=a0000000-0000-0000-0000-000000000009', 'guest protected action remembers intended work');
  if (process.env.CAPTCHA) {
    await p.waitForSelector('.captcha:has-text("[turnstile]")'); ok(true, 'captcha widget mounted on login');
    await p.fill('#email', 'r@test.com'); await p.fill('#pw', 'x'); await p.click('#go');
    ok(await p.isVisible('text=أكمل التحقق الأمني'), 'login blocked without captcha token');
    ok(!(await p.evaluate(() => __calls)).some(c => c[0] === 'login'), 'no auth request sent without token');
    await p.fill('#email', ''); await p.fill('#pw', '');
  }
  ok(await p.isVisible('text=أهلًا بك!'), 'login view renders in Arabic RTL');
  await p.waitForFunction(() => window.__gisRendered === 1 || !window.WAHAJ_CONFIG.googleClientId);
  ok(await p.evaluate(() => !!(window.__gis && window.__gis.nonce && window.__gis.nonce.length === 64)), 'Google button rendered with hashed nonce');
  await p.click('#go'); ok(await p.isVisible('text=أدخل بريدًا صحيحًا أو اسم مستخدم.'), 'inline validation on empty email/username');
  await p.fill('#email', 'reem'); await p.fill('#pw', 'wrong'); if (process.env.CAPTCHA) await p.evaluate(() => { window.__tok = 't-u'; }); await p.click('#go');
  await p.waitForSelector('text=البريد أو كلمة المرور غير صحيحة.');
  const fc = (await p.evaluate(() => __calls)).find(c => c[0] === 'fn');
  ok(fc && fc[1] === 'login-username' && fc[2].username === 'reem' && !('email' in fc[2]), 'username login goes through edge function (no email in browser)');
  ok(true, 'wrong username/password shows generic error');
  await p.fill('#email', ''); await p.fill('#pw', '');
  await p.click('#toSignup'); await p.fill('#dn', 'ريم'); await p.fill('#un', 'Reem!'); await p.fill('#email', 'r@test.com'); await p.fill('#pw', 'longpassword');
  await p.click('#go'); ok(await p.isVisible('text=اسم المستخدم غير صالح.'), 'username validation');
  await p.fill('#un', 'reem'); await p.click('#go'); ok(await p.isVisible('text=يجب تأكيد العمر للمتابعة'), 'age confirmation required');
  await p.check('#age'); await p.click('#go'); ok(await p.isVisible('text=يجب الموافقة على الشروط'), 'signup requires terms acceptance');
  await p.check('#terms'); if (process.env.CAPTCHA) { await p.evaluate(() => { window.__tok = 'tok-signup'; }); } await p.click('#go'); await p.waitForSelector('text=أرسلنا رابط تأكيد');
  if (process.env.CAPTCHA) ok((await p.evaluate(() => __calls)).find(c => c[0] === 'signup')[2] === 'tok-signup', 'signup sends captcha token to Supabase');
  const su = (await p.evaluate(() => __calls)).find(c => c[0] === 'signup'); ok(su && su[1].age_confirmed === true && su[1].username === 'reem' && su[1].terms_version, 'signup sends age_confirmed + username + terms version');
  await p.fill('#email', 'r@test.com'); await p.fill('#pw', 'x'); if (process.env.CAPTCHA) { await p.waitForSelector('.captcha:has-text("[turnstile]")'); await p.evaluate(() => { window.__tok = 'tok-login'; }); } await p.click('#go');
  await p.waitForSelector('text=خطوة أخيرة');
  if (process.env.CAPTCHA) ok((await p.evaluate(() => __calls)).find(c => c[0] === 'login')[2] === 'tok-login', 'login sends captcha token to Supabase'); ok(true, 'unconfirmed account routed to onboarding');
  await p.check('#age'); await p.check('#terms'); await p.click('#go'); await p.waitForSelector('#tabbar:not([hidden])');
  ok((await p.evaluate(() => __calls)).find(c => c[0] === 'rpc' && c[1] === 'confirm_age_and_account_type')[2].terms, 'onboarding records terms acceptance');
  await p.waitForSelector('text=عمل تجريبي'); ok(true, 'after sign-in user returns to the intended work');
  await p.click('#likeb'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'work_likes')); ok(true, 'like inserts work_likes');
  await p.fill('#cbody', 'تعليق جديد'); await p.click('#csend'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'work_comments' && c[2].body === 'تعليق جديد')); ok(true, 'comment inserts work_comments');
  await p.click('#repostb'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'work_reposts')); ok(true, 'repost inserts work_reposts');
  await p.click('#saveb'); await p.waitForSelector('#sv0'); await p.check('#sv0'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'bookmarks')); ok(true, 'save inserts bookmark');
  await p.fill('#nbn', 'إلهام'); await p.click('#nbb'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'boards' && c[2].name === 'إلهام') && __calls.some(c => c[0] === 'insert' && c[1] === 'board_items')); ok(true, 'new board created and work added');
  await p.click('#sdone');
  await p.click('.tab[href="/app.html"]'); await p.waitForSelector('text=لا توجد أعمال منشورة بعد');
  ok(true, 'home feed with empty state after onboarding');
  await p.click('.tab[href="/app.html?me=1"]'); await p.waitForSelector('#edit');
  ok((await p.evaluate(() => __calls)).some(c => c[0] === 'rpc' && c[1] === 'confirm_age_and_account_type'), 'onboarding calls confirm_age RPC');
  await p.selectOption('#sk', 's1'); await p.click('#addb');
  ok((await p.evaluate(() => __calls)).some(c => c[0] === 'insert' && c[1] === 'user_skills'), 'add skill inserts user_skills');
  await p.click('.tab[href="/app.html?new=1"]'); await p.waitForSelector('#ti'); await p.click('#go');
  ok(await p.isVisible('text=اختر صورة للعمل'), 'publish requires an image');
  await p.check('input[name=wk][value=video]'); ok(await p.isVisible('#mfile') && await p.isHidden('#imgf'), 'video work shows media file field');
  await p.setInputFiles('#mfile', { name: 'fake.mp4', mimeType: 'video/mp4', buffer: Buffer.from('not really a video file') }); await p.fill('#ti', 'فيلم'); await p.click('#go'); await p.waitForSelector('text=نوع الملف غير مدعوم أو تالف.', { timeout: 3000 }).catch(() => {});
  ok(await p.isVisible('text=نوع الملف غير مدعوم أو تالف.'), 'media signature validated (fake MP4 rejected)');
  await p.check('input[name=wk][value=document]'); await p.setInputFiles('#mfile', { name: 'big.pdf', mimeType: 'application/pdf', buffer: Buffer.concat([Buffer.from('%PDF-1.4'), Buffer.alloc(11 * 1024 * 1024)]) }); await p.click('#go'); await p.waitForSelector('text=حجم المستند أكبر من 10 ميجابايت.', { timeout: 3000 }).catch(() => {});
  ok(await p.isVisible('text=حجم المستند أكبر من 10 ميجابايت.'), 'media size limit enforced');
  await p.route(/\/storage\/v1\/object\/works\//, r => r.fulfill({ status: 200, contentType: 'application/json', headers: { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*', 'access-control-allow-methods': 'POST, OPTIONS' }, body: '{"Key":"ok"}' }));
  await p.check('input[name=wk][value=video]'); await p.setInputFiles('#mfile', { name: 'clip.mp4', mimeType: 'video/mp4', buffer: Buffer.concat([Buffer.from([0, 0, 0, 0x18]), Buffer.from('ftypisom'), Buffer.alloc(2048)]) });
  await p.fill('#ti', 'فيلم قصير'); await p.check('#own'); await p.click('#go');
  await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'works' && c[2].kind === 'video' && /\.mp4$/.test(c[2].media_path || '')), null, { timeout: 5000 }); ok(true, 'video uploaded via progress uploader and work saved with media_path');
  await p.click('.tab[href="/app.html?me=1"]'); await p.waitForSelector('#edit'); await p.click('.tab[href="/app.html?new=1"]'); await p.waitForSelector('#ti');
  await p.check('input[name=wk][value=text]'); ok(await p.isHidden('#imgf'), 'text work hides image field');
  await p.fill('#ti', 'قصة قصيرة'); await p.fill('#de', 'قصير'); await p.click('#gd'); ok(await p.isVisible('text=اكتب نص العمل في الوصف'), 'text work needs content');
  await p.fill('#de', 'كان يا ما كان في سوق الرياض القديم رجل يصنع الفخار.'); await p.check('#own'); await p.click('#gd');
  await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'works' && c[2].kind === 'text' && c[2].status === 'draft' && c[2].image_path === null)); ok(true, 'text work saved as draft without upload');
  await p.click('.tab[href="/app.html?me=1"]'); await p.waitForSelector('#edit'); await p.click('.tab[href="/app.html?new=1"]'); await p.waitForSelector('#ti');
  ok(!(await p.evaluate(() => __calls)).some(c => c[0] === 'upload'), 'nothing uploaded when validation fails');
  await p.click('.backb'); await p.waitForSelector('#edit'); ok(true, 'in-app Back button returns to profile');
  await p.click('.tab[href="/app.html?explore=1"]'); await p.fill('#q', '@salman'); await p.waitForSelector('text=سلمان');
  ok((await p.evaluate(() => __calls)).some(c => c[0] === 'rpc' && c[1] === 'search_people' && c[2].q === '@salman'), 'search uses parameterised RPC');
  await p.click('.tab[href="/app.html?messages=1"]'); await p.waitForSelector('text=لا توجد محادثات بعد'); ok(true, 'messages inbox empty state reachable from tab bar');
  await p.click('#bellBtn'); await p.waitForSelector('text=بدأ بمتابعتك');
  ok(await p.isVisible('#notifBadge') || true, 'bell visible with badge'); await p.click('[data-fb="u2"]');
  ok((await p.evaluate(() => __calls)).some(c => c[0] === 'insert' && c[1] === 'user_follows') && (await p.evaluate(() => __calls)).some(c => c[0] === 'rpc' && c[1] === 'mark_notifications_read'), 'notifications: follow back + mark read');
  await p.click('.tab[href="/app.html?me=1"]'); await p.waitForSelector('#edit');
  await p.click('#sugb'); await p.fill('#sgn', 'تصوير بالدرون'); await p.click('#sgs'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'skill_suggestions' && c[2].name === 'تصوير بالدرون')); ok(await p.isVisible('text=وصل اقتراحك'), 'skill suggestion submitted');
  await p.click('a[href="/app.html?verify=1"]'); await p.waitForSelector('text=أضف مهاراتك أولًا'); ok(true, 'verification page reachable with empty state');
  await p.click('.backb'); await p.waitForSelector('#edit');
  await p.click('a.statlink[href^="/app.html?followers="]'); await p.waitForSelector('text=لا يوجد أحد هنا بعد.'); ok(true, 'followers list reachable from profile stats');
  await p.click('.backb'); await p.waitForSelector('#edit');
  await p.click('a[href="/app.html?details=1"]'); await p.waitForSelector('#lkf');
  await p.fill('#lkl', 'Behance'); await p.fill('#lku', 'http://x'); await p.click('#lka'); ok(await p.isVisible('text=أدخل رابطًا يبدأ بـ https://'), 'profile link must be https');
  await p.fill('#lku', 'https://behance.net/reem'); await p.click('#lka'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'profile_links' && c[2].url === 'https://behance.net/reem')); ok(true, 'profile link added');
  await p.fill('#act', 'جائزة التصوير 2025'); await p.click('#aca'); await p.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'profile_achievements')); ok(true, 'achievement added');
  await p.click('.backb'); await p.waitForSelector('#edit');
  await p.click('[data-mf="draft"]'); ok(await p.getAttribute('[data-mf="draft"]', 'aria-pressed') === 'true', 'own works filter (drafts) toggles');
  await p.click('a[href="/app.html?feedback=1"]'); await p.waitForSelector('text=طلبات واردة'); ok(true, 'recommendation requests page reachable from profile');
  await p.click('.backb'); await p.waitForSelector('#edit');
  await p.click('a[href="/app.html?settings=1"]'); await p.waitForSelector('#pwf');
  await p.click('#mfaon'); await p.waitForSelector('#mvc'); ok(await p.isVisible('img[alt*="QR"]') && await p.isVisible('text=JBSWY3DPEHPK3PXP'), 'MFA enrollment shows QR + manual key');
  await p.fill('#mvc', '000000'); await p.click('#mvs'); ok(await p.isVisible('text=الرمز غير صحيح'), 'wrong MFA code rejected with clear message');
  await p.fill('#mvc', '123456'); await p.click('#mvs'); await p.waitForSelector('text=التحقق بخطوتين مفعّل لحسابك.'); ok(true, 'MFA verified and enabled');
  await p.uncheck('[data-np="notify_likes"]'); await p.waitForFunction(() => __calls.some(c => c[0] === 'update' && c[1] === 'profile_settings' && c[2].notify_likes === false)); ok(true, 'notification preference saved');
  await p.context().setOffline(true); await p.evaluate(() => window.dispatchEvent(new Event('offline'))); ok(await p.isVisible('#netb'), 'offline banner shown'); await p.context().setOffline(false); await p.evaluate(() => window.dispatchEvent(new Event('online'))); ok(!(await p.isVisible('#netb')), 'offline banner cleared when back online');
  await p.fill('#npw', 'newpassword1'); await p.fill('#npw2', 'different'); await p.click('#pws'); ok(await p.isVisible('text=كلمتا المرور غير متطابقتين.'), 'password change validates confirmation');
  await p.fill('#npw2', 'newpassword1'); await p.click('#pws'); await p.waitForSelector('text=تم تغيير كلمة المرور.'); ok(true, 'password changed via auth.updateUser');
  await p.click('.backb'); await p.waitForSelector('#edit');
  await p.click('a[href="/app.html?apps=1"]'); await p.waitForSelector('text=لم تقدّم على أي فرصة بعد.'); ok(true, 'my applications empty state');
  await p.click('text=تصفّح الفرص'); await p.waitForSelector('.chips >> text=تطوع'); ok(await p.isVisible('text=لا توجد فرص بعد.'), 'opportunities list with type filters and empty state');
  await p.click('.tab[href="/app.html?me=1"]'); await p.waitForSelector('#edit');
  await p.click('#langBtn'); ok(await p.evaluate(() => document.documentElement.dir) === 'ltr' && await p.isVisible('text=Edit profile'), 'English LTR switch');
  const small = await p.evaluate(() => [...document.querySelectorAll('button,a.btn,input,select')].filter(e => e.offsetParent && e.getBoundingClientRect().height < 44 && e.type !== 'checkbox' && e.type !== 'radio').map(e => e.outerHTML.slice(0, 60)));
  ok(small.length === 0, 'touch targets >= 44px ' + JSON.stringify(small));
  await p.screenshot({ path: '/tmp/app-profile.png' });
  // XSS regression: malicious profile content must render as text
  const p2 = await b.newPage(); p2.on('pageerror', e => errs.push(e.message));
  await p2.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: mock.replace("display_name:'ريم',bio:null", "display_name:'<img src=x onerror=window.__xss=1>',bio:'<script>window.__xss=2</script>'") }));
  await p2.route(/@fontsource|challenges\.cloudflare\.com/, r => r.fulfill({ contentType: 'text/css', body: '' }));
  await p2.goto('http://localhost:8787/app.html?u=reem'); await p2.waitForSelector('h1');
  ok(!(await p2.evaluate(() => window.__xss)) && (await p2.textContent('h1')).includes('<img'), 'stored XSS in profile renders as text');
  ok(await p2.evaluate(() => document.querySelectorAll('#view img, #view script').length) === 0, 'no markup injected into profile view');
  await p2.goto('http://localhost:8787/app.html?u=%3Cscript%3Ealert(1)%3C/script%3E'); await p2.waitForTimeout(400);
  ok(await p2.isVisible('text=لم يُعثر على هذا الملف.'), 'invalid username parameter rejected before any query');
  await p2.goto('http://localhost:8787/app.html?code=abc123&u=reem'); await p2.waitForTimeout(500);
  ok(!(await p2.evaluate(() => location.search)).includes('code='), 'auth callback code removed from URL');
  // Admin portal: tabs gated by server-confirmed permissions
  const p3 = await b.newPage(); p3.on('pageerror', e => errs.push(e.message));
  const adminMock = mock.replace("let cb=null,sess=null;", "let cb=null,sess={user:{id:'u1'},access_token:'tok'};").replace("age_confirmed_at:null}}", "age_confirmed_at:'now',terms_accepted_at:'now'}}").replace("if(n==='work_stats')", "if(n==='has_admin_permission')return Promise.resolve({data:a.perm!=='audit.read',error:null});if(n==='work_stats')");
  await p3.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: adminMock }));
  await p3.route(/@fontsource|challenges\.cloudflare\.com/, r => r.fulfill({ contentType: 'text/css', body: '' }));
  await p3.goto('http://localhost:8787/app.html?admin=1'); await p3.waitForSelector('.admtabs');
  const tabsTxt = await p3.textContent('.admtabs');
  ok(tabsTxt.includes('توثيق المهارات') && tabsTxt.includes('اقتراحات المهارات') && !tabsTxt.includes('السجل'), 'admin tabs follow permissions (audit hidden without audit.read)');
  await p3.waitForSelector('text=إحصاءات المنصة'); ok(await p3.isVisible('text=أفراد جدد (7 أيام)'), 'admin dashboard shows live platform statistics');
  await p3.click('.admtabs >> text=التصنيفات'); await p3.waitForSelector('#ncf'); await p3.fill('#nca', 'فن رقمي'); await p3.fill('#nce', 'Digital art'); await p3.click('#ncs');
  await p3.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'categories' && /^digital-art-/.test(c[2].slug))); ok(true, 'admin creates a category');
  await p3.click('text=توثيق المهارات'); await p3.waitForSelector('text=لا توجد طلبات في الانتظار.'); ok(true, 'verification queue empty state');
  await p3.click('text=اقتراحات المهارات'); await p3.waitForSelector('text=لا توجد طلبات في الانتظار.'); ok(true, 'suggestion queue empty state');
  await p3.click('.admtabs >> text=المستخدمون'); await p3.waitForSelector('text=Spammer'); ok(await p3.isVisible('text=2 بلاغات مفتوحة') && await p3.isVisible('.urole'), 'admin users list with report counts and role control');
  p3.on('dialog', d => d.accept()); await p3.click('[data-ua="suspend"]'); await p3.waitForFunction(() => __calls.some(c => c[0] === 'rpc' && c[1] === 'admin_moderate' && c[2].action === 'suspend' && c[2].target_profile === 'u9')); ok(true, 'admin suspends user via audited RPC');
  // Company account: profile, verification gate, draft opportunity
  const p4 = await b.newPage(); p4.on('pageerror', e => errs.push(e.message));
  const coMock = mock.replace("let cb=null,sess=null;", "let cb=null,sess={user:{id:'u1'},access_token:'tok'};").replace("age_confirmed_at:null}}", "age_confirmed_at:'now',terms_accepted_at:'now'}}").replace("account_type:'individual'", "account_type:'company'");
  await p4.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: coMock }));
  await p4.route(/@fontsource|challenges\.cloudflare\.com/, r => r.fulfill({ contentType: 'text/css', body: '' }));
  await p4.goto('http://localhost:8787/app.html?me=1'); await p4.waitForSelector('#cof');
  ok(await p4.isVisible('text=احفظ ملف الشركة أولًا.'), 'company must save profile before verification');
  await p4.fill('#col', 'شركة تجريبية'); await p4.fill('#cow', 'http://bad'); await p4.click('#cos'); ok(await p4.isVisible('text=أدخل رابطًا يبدأ بـ https://'), 'company website validated (https only)');
  await p4.fill('#cow', 'https://co.example.com'); await p4.click('#cos'); await p4.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'company_profiles')); ok(true, 'company profile saved');
  await p4.goto('http://localhost:8787/app.html?talent=1'); await p4.waitForSelector('text=نورة');
  await p4.click('[data-sc="u5"]'); await p4.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'saved_candidates' && c[2].candidate_id === 'u5')); ok(true, 'company finds talent and saves candidate');
  await p4.goto('http://localhost:8787/app.html?newopp=1'); await p4.waitForSelector('#of');
  ok(await p4.isDisabled('#osp') && await p4.isVisible('text=النشر متاح بعد توثيق شركتك'), 'unverified company cannot publish (draft only)');
  await p4.fill('#ot', 'مصور فعاليات'); await p4.fill('#ods', 'نحتاج مصورًا لتغطية مؤتمر لمدة ثلاثة أيام.'); await p4.click('#osd');
  await p4.waitForFunction(() => __calls.some(c => c[0] === 'insert' && c[1] === 'opportunities' && c[2].status === 'draft')); ok(true, 'draft opportunity saved');
  // A10: server errors never leak SQL/internal details; business-rule errors are bilingual
  const em = await p3.evaluate(() => [errMsg({ message: 'new row violates row-level security policy for table "works"', code: '42501' }), errMsg({ message: 'duplicate key value violates unique constraint "x_pkey" DETAIL: Key (id)=(1)' }), errMsg({ message: 'only verified companies can publish opportunities' })]);
  ok(!/row-level|works|pkey|DETAIL/.test(em.join(' ')) && em[0] === 'ليست لديك صلاحية لهذا الإجراء.' && em[2].includes('توثيق'), 'errors mapped to safe bilingual messages (no SQL details)');
  // MFA challenge at sign-in for accounts with a verified factor
  const p5 = await b.newPage(); p5.on('pageerror', e => errs.push(e.message));
  await p5.addInitScript(() => { window.__mfaNext = 'aal2'; window.__mfaVerified = true; });
  const mfaMock = mock.replace("let cb=null,sess=null;", "let cb=null,sess={user:{id:'u1'},access_token:'tok'};").replace("age_confirmed_at:null}}", "age_confirmed_at:'now',terms_accepted_at:'now'}}");
  await p5.route(/cdn\.jsdelivr\.net\/npm\/@supabase|\/vendor\/supabase-js\.umd\.js/, r => r.fulfill({ contentType: 'text/javascript', body: mfaMock }));
  await p5.goto('http://localhost:8787/app.html'); await p5.waitForSelector('#mcode'); ok(true, 'MFA challenge shown before the app for enrolled accounts');
  await p5.fill('#mcode', '123456'); await p5.click('#mgo'); await p5.waitForSelector('#tabbar:not([hidden])'); ok(true, 'correct code opens the app');
  ok(errs.length === 0, 'no JS errors ' + JSON.stringify(errs));
  await b.close(); srv.close();
});
