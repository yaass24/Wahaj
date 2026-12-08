const T={ar:{n1:'اكتشف',n2:'المواهب',n3:'الفرص',n4:'عن وهج',login:'تسجيل الدخول',join:'انضم إلى المجتمع',explore:'استكشف الأعمال',kick:'مجتمع إبداعي ومهني',hero:'لكل موهبة<br><em>وهج</em>',heroP:'وهج مساحة تعرض فيها ما تتقنه فعلًا: أعمال أصلية، ومهارات موثّقة، وفرص تأتي إليك — بغض النظر عن شهادتك أو خبرتك السابقة.',s1k:'كيف يعمل',s1h:'من المهارة إلى الفرصة، عبر عمل حقيقي.',s1p:'أضف مهاراتك، انشر أعمالك الأصلية، واطلب توثيق المهارة من فريق وهج. الشركات الموثقة تكتشفك من خلال ما تنجزه.',f1h:'ملف يشبهك',f1p:'صمّم صفحتك بالكتل والقوالب: معرض، مشاريع، مهارات، توصيات.',f2h:'مهارات موثّقة',f2p:'شارة التوثيق تُمنح لكل مهارة على حدة بعد مراجعة دليل أصلي.',f3h:'فرص من شركات موثّقة',f3p:'وظائف، عمل حر، تعاون، تطوع، ومسابقات من جهات معتمدة.',joinH:'ابدأ،<br>واجعل <em>موهبتك</em> تُرى.',foot:'© 2026 وهج',pname:'ريم العتيبي',prole:'مصممة ورسامة · الرياض',st1:'عمل',st2:'متابع',st3:'تقييم',pt:['الأعمال','البوردات','عن ريم','التوصيات'],msg:'رسالة',follow:'متابعة',c1:'يُخفى زر الرسالة إذا كانت إعدادات الخصوصية لا تسمح.',lh:'أهلًا بك!',lp:'سجّل دخولك أو أنشئ حسابًا في ثوانٍ',google:'المتابعة مع Google',or:'أو',email:'البريد الإلكتروني',pass:'كلمة المرور',noacc:'ليس لديك حساب؟',c2:'عند أول دخول بـ Google يُطلب تأكيد العمر 18+ ونوع الحساب.',sk:['+رسم رقمي','+تصميم هوية','خط عربي','طباعة'],cap:['ريم · خط عربي','سلمان · برمجة','نورة · تصوير','د. هيا · بحث علمي','فهد · موسيقى','عمر · شعر','لمى · رسم','بدر · تصميم ثلاثي الأبعاد'],poem:'«ما الضوءُ إلا يدٌ تعلّمت الصبرَ على العتمة»',poemBy:'عمر · كتابة'},
en:{n1:'Discover',n2:'Talent',n3:'Opportunities',n4:'About',login:'Log in',join:'Join the community',explore:'Explore work',kick:'A creative & professional community',hero:'Every Talent<br>Has a <em>Spark</em>',heroP:'WAHAJ is where you show what you can actually do: original work, verified skills, and opportunities that find you — whatever your degree or background.',s1k:'How it works',s1h:'From skill to opportunity, through real work.',s1p:'Add your skills, publish original work, and request skill verification from the WAHAJ team. Verified companies discover you by what you make.',f1h:'A profile that is yours',f1p:'Build your page from blocks and templates: gallery, projects, skills, recommendations.',f2h:'Verified skills',f2p:'Badges are granted per skill, after review of original evidence.',f3h:'Opportunities from verified companies',f3p:'Jobs, freelance, collaborations, volunteering and competitions.',joinH:'Start, and let<br>your <em>talent</em> be seen.',foot:'© 2026 WAHAJ',pname:'Reem Alotaibi',prole:'Designer & illustrator · Riyadh',st1:'Works',st2:'Followers',st3:'Reviews',pt:['Works','Boards','About','Recommendations'],msg:'Message',follow:'Follow',c1:'The message button is hidden when privacy settings do not allow it.',lh:'Welcome!',lp:'Log in or create an account in seconds',google:'Continue with Google',or:'or',email:'Email',pass:'Password',noacc:'No account?',c2:'On first Google sign-in we ask for 18+ confirmation and account type.',sk:['+Digital painting','+Brand identity','Calligraphy','Printmaking'],cap:['Reem · Calligraphy','Salman · Code','Noura · Photography','Dr. Haya · Research','Fahad · Music','Omar · Poetry','Lama · Illustration','Bader · 3D design'],poem:'“Light is only a hand that learned patience with the dark.”',poemBy:'Omar · Writing'}};
// Original generative artworks (no third-party media)
function rnd(s){return()=>(s=Math.sin(s)*10000,s-Math.floor(s))}
const art={
 orbs:(s,w,h)=>{const r=rnd(s),c=['#6B0F2B','#FFBD24','#171717','#E9D5C9','#C24D2C'];let o=`<rect width="${w}" height="${h}" fill="#F3EEE8"/>`;for(let i=0;i<7;i++)o+=`<circle cx="${r()*w}" cy="${r()*h}" r="${20+r()*w/3}" fill="${c[i%5]}" opacity="${.55+r()*.4}"/>`;return o},
 lines:(s,w,h)=>{const r=rnd(s);let o=`<rect width="${w}" height="${h}" fill="#101418"/>`;for(let i=0;i<40;i++){const y=i*h/40;o+=`<path d="M0 ${y} Q ${w/2} ${y+(r()-.5)*120} ${w} ${y}" stroke="${i%7?'#4A5A6A':'#FFBD24'}" fill="none" stroke-width="1.2"/>`}return o},
 dune:(s,w,h)=>{const r=rnd(s);let o=`<rect width="${w}" height="${h}" fill="#EBC9A0"/><circle cx="${w*.7}" cy="${h*.3}" r="${w*.12}" fill="#FFF3DA"/>`;['#D9A46B','#C07A45','#8E4A2A','#5A2A1A'].forEach((c,i)=>{const y=h*(.5+i*.13);o+=`<path d="M0 ${y} C ${w*.3} ${y-40-r()*30} ${w*.6} ${y+30} ${w} ${y-20} V ${h} H 0Z" fill="${c}"/>`});return o},
 cal:(s,w,h)=>`<rect width="${w}" height="${h}" fill="#F7F1E6"/><text x="50%" y="58%" text-anchor="middle" font-family="IBM Plex Sans Arabic" font-weight="700" font-size="${w*.42}" fill="#6B0F2B">نور</text><circle cx="${w*.72}" cy="${h*.25}" r="6" fill="#FFBD24"/>`,
 wave:(s,w,h)=>{const r=rnd(s);let o=`<rect width="${w}" height="${h}" fill="#6B0F2B"/>`;for(let i=0;i<48;i++){const bh=10+Math.abs(Math.sin(i/4))*h*.5*r()+8;o+=`<rect x="${i*w/48+1}" y="${(h-bh)/2}" width="${w/48-3}" height="${bh}" rx="2" fill="#fff" opacity=".9"/>`}return o},
 chart:(s,w,h)=>{const r=rnd(s);let p='',x=0;for(let i=0;i<=20;i++){p+=`${i?'L':'M'}${i*w/20} ${h*.75-Math.log(i+1)*h*.18-r()*14}`}return `<rect width="${w}" height="${h}" fill="#fff"/>${[1,2,3].map(i=>`<line x1="0" x2="${w}" y1="${h*i/4}" y2="${h*i/4}" stroke="#E5E5E5"/>`).join('')}<path d="${p}" fill="none" stroke="#171717" stroke-width="2.5"/><text x="16" y="28" font-family="IBM Plex Sans" font-size="13" fill="#737373">fig. 3 — growth rate</text>`},
 grid:(s,w,h)=>{const r=rnd(s),c=['#171717','#6B0F2B','#FFBD24','#fff'];let o=`<rect width="${w}" height="${h}" fill="#fff"/>`;const n=6;for(let i=0;i<n;i++)for(let j=0;j<n;j++){const k=Math.floor(r()*4);o+=k==3?'':`<rect x="${i*w/n+3}" y="${j*h/n+3}" width="${w/n-6}" height="${h/n-6}" rx="${r()>.6?w/n:0}" fill="${c[k]}"/>`}return o},
};
const svg=(k,s,w=400,h=400)=>`<svg viewBox="0 0 ${w} ${h}" preserveAspectRatio="xMidYMid slice" aria-hidden="true">${art[k](s,w,h)}</svg>`;
let L='ar';
const wallSpec=[['cal',5,5,0],['code',4,3,1],['dune',3,6,2],['chart',4,3,3],['wave',3,3,4],['poem',4,3,5],['orbs',5,4,6],['grid',3,4,7]];
function wall(){const t=T[L];return wallSpec.map(([k,c,r,i],n)=>{const st=`grid-column:span ${c};grid-row:span ${r}`;
 if(k=='code')return `<div class="tile code-tile" style="${st}"><div><b>const</b> spark = (talent) =&gt;<br>&nbsp;&nbsp;talent.<b>work</b>()<br>&nbsp;&nbsp;&nbsp;&nbsp;.evidence()<br>&nbsp;&nbsp;&nbsp;&nbsp;.recognise();</div><div style="margin-top:14px;color:#737373">// ${t.cap[1]}</div></div>`;
 if(k=='poem')return `<div class="tile text-tile" style="${st}"><q>${t.poem}</q><span style="font-size:12px;color:#737373">${t.poemBy}</span></div>`;
 return `<div class="tile" style="${st}">${svg(k,n+3)}<span class="cap"><span class="mono">${t.cap[i][0]}</span>${t.cap[i]}</span></div>`}).join('')}
function render(){const t=T[L];document.documentElement.lang=L;document.documentElement.dir=L=='ar'?'rtl':'ltr';
 document.querySelectorAll('[data-t]').forEach(e=>e.textContent=t[e.dataset.t]);document.querySelectorAll('[data-h]').forEach(e=>e.innerHTML=t[e.dataset.h]);
 document.getElementById('discover').innerHTML=wall();
 document.getElementById('lang').textContent=L=='ar'?'English':'العربية';}
document.getElementById('lang').onclick=()=>{L=L=='ar'?'en':'ar';render()};render();

// ---- Live showcase: real public works from WAHAJ creators (falls back to the generated art) ----
let live = null;
const escH = v => String(v ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const spans = [[5,5],[4,3],[3,6],[4,3],[3,3],[4,3],[5,4],[3,4]];
function liveWall(){
  return live.map((w, i) => { const [c, r] = spans[i % spans.length]; const o = w.profiles || {};
    return `<a class="tile" href="/app.html?w=${encodeURIComponent(w.id)}" style="grid-column:span ${c};grid-row:span ${r}">`
      + `<img src="${escH(w.url)}" alt="${escH(w.title)}" loading="lazy" draggable="false">`
      + `<span class="cap"><span class="mono">${escH((o.display_name || '?')[0])}</span>${escH(o.display_name || '')} · ${escH(w.title)}</span></a>`; }).join('');
}
const baseRender = render;
render = function(){ baseRender(); if (live) document.getElementById('discover').innerHTML = liveWall(); };
(async () => {
  try {
    const cfg = window.WAHAJ_CONFIG || {};
    if (!window.supabase || !cfg.supabaseUrl || cfg.supabaseUrl.includes('YOUR-PROJECT')) return;
    const sb = window.supabase.createClient(cfg.supabaseUrl, cfg.supabaseAnonKey, { auth: { persistSession: false } });
    const { data } = await sb.from('works').select('id,title,image_path,profiles(display_name)').eq('visibility', 'public').not('image_path', 'is', null).order('created_at', { ascending: false }).limit(8);
    if (!data || data.length < 4) return; // not enough real works yet: keep the generated showcase
    const { data: signed } = await sb.storage.from('works').createSignedUrls(data.map(w => w.image_path), 3600);
    const map = Object.fromEntries((signed || []).filter(x => x.signedUrl).map(x => [x.path, x.signedUrl]));
    live = data.filter(w => map[w.image_path]).map(w => ({ ...w, url: map[w.image_path] }));
    if (live.length >= 4) render(); else live = null;
  } catch { live = null; }
})();

// ---- Signed-in state: show the user's identity and quick actions instead of Log in / Join ----
let viewer = null;
const UI = { ar: { addWork: 'أضف عملًا', myProfile: 'ملفي الشخصي', openApp: 'الرئيسية' }, en: { addWork: 'Add work', myProfile: 'My profile', openApp: 'Home' } };
function applyViewer(){
  if (!viewer) return;
  const u = UI[L], acts = document.querySelector('.top .acts'); if (!acts) return;
  const name = escH(viewer.display_name || viewer.username || '');
  acts.innerHTML = `<button class="btn" id="lang" type="button">${L === 'ar' ? 'English' : 'العربية'}</button>`
    + `<a class="btn p" href="/app.html?new=1">${u.addWork}</a>`
    + `<a class="btn me" href="/app.html?me=1" aria-label="${u.myProfile}: ${name}"><span class="mono" aria-hidden="true">${escH((viewer.display_name || '?')[0])}</span><span class="nm">${name}</span></a>`;
  document.getElementById('lang').onclick = () => { L = L == 'ar' ? 'en' : 'ar'; render(); };
  // signed-in: every 'Join' call-to-action becomes 'Add work' (drop data-t so re-renders never restore 'Join')
  document.querySelectorAll('[data-t="join"], [data-v="join"]').forEach(a => { a.removeAttribute('data-t'); a.setAttribute('data-v', 'join'); a.href = '/app.html?new=1'; a.textContent = u.addWork; });
  document.querySelectorAll('[data-t="login"]').forEach(a => { a.hidden = true; });
  document.querySelectorAll('.top nav a[data-t="n3"]').forEach(a => { a.href = '/app.html'; });
}
const renderLive = render;
render = function(){ renderLive(); applyViewer(); };
(async () => {
  try {
    const cfg = window.WAHAJ_CONFIG || {};
    if (!window.supabase || !cfg.supabaseUrl || cfg.supabaseUrl.includes('YOUR-PROJECT')) return;
    const sbAuth = window.supabase.createClient(cfg.supabaseUrl, cfg.supabaseAnonKey, { auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: false } });
    const { data } = await sbAuth.auth.getSession();
    if (!data.session) return;
    const { data: p } = await sbAuth.from('profiles').select('username,display_name').eq('id', data.session.user.id).maybeSingle();
    if (p) { viewer = p; render(); }
  } catch { /* stay in signed-out mode */ }
})();
