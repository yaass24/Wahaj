// One home: signed-in people go straight to the app (feed + bottom tab bar); this page is for visitors.
(function(){try{for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);if(/^sb-.+-auth-token$/.test(k)&&localStorage.getItem(k)){location.replace('/app.html');return}}}catch{}})();
// WAHAJ home: a Pinterest-style feed of real public works (no sample/fake content).
const T={
 ar:{aboutH:'خلّ شغلك<br>يتكلم عنك',aboutP1:'وهج مجتمع لـ<mark>المبدعين</mark> و<mark class="p">أصحاب المهارات</mark> في الخليج. تعرض أعمالك الأصلية، وتربط مهاراتك بأدلة حقيقية، ويوصلك الناس من خلال ما تنجزه.',aboutP2:'خطاط، مصوّر، مبرمج، مصمم، كاتب… ما يهم وش شهادتك، <mark>اللي يهم وش تقدر تسوي</mark>.',areYou:'هل أنت…',q1:'…عندك موهبة وما تدري وين تعرضها؟',a1:'أنشئ ملفك مجانًا وارفع أعمالك: صور، فيديو، صوت، ملفات PDF أو نصوص. كل عمل تنشره يصير جزءًا من سجل يثبت مهارتك.',q2:'…تبي شغلك يتكلم عنك أكثر من شهادتك؟',a2:'اربط كل مهارة بأعمالك، واجمع توصيات ومراجعات من ناس اشتغلت معهم. رابط ملفك في وهج يصير سيرتك الذاتية.',q3:'…تدوّر على مواهب لمشروعك أو شركتك؟',a3:'ابحث عن المواهب حسب المهارة، واحفظ المرشحين، وانشر فرصك واستقبل الطلبات في مكان واحد.',stepsH:'كيف يشتغل وهج',st1:'مهارة',st1p:'اختر ما تتقنه',st2:'عمل أصلي',st2p:'انشر ما أنجزته',st3:'دليل',st3p:'توصيات ومراجعات',st4:'فرصة',st4p:'يكتشفك الناس والشركات',joinP:'التسجيل مجاني، للأعمار 18 سنة فأكثر.',login:'دخول',join:'انضم',join2:'انضم إلى المجتمع',more:'عرض المزيد',explore:'تصفّح الأعمال',kick:'مجتمع إبداعي ومهني',hero:'لكل موهبة<br><em>وهج</em>',heroP:'وهج مساحة تعرض فيها ما تتقنه فعلًا: أعمالك الأصلية ومهاراتك، ويكتشفك الناس من خلال ما تنجزه — بغض النظر عن شهادتك أو خبرتك.',hc1:'خط عربي',hc2:'تصوير',hc3:'برمجة',latest:'اكتشف',seeAll:'عرض الكل',s1h:'كيف يعمل وهج',f1h:'ملف يشبهك',f1p:'صورتك ونبذتك ومهاراتك ومستواك في كل مهارة، في صفحة واحدة.',f2h:'انشر أعمالك',f2p:'ارفع أعمالك الأصلية بكل أنواعها، وتظهر للناس في الصفحة الرئيسية والاستكشاف.',f3h:'تواصل وتابِع',f3p:'تابع المبدعين، وراسلهم برسائل خاصة، وتحكّم بمن يراسلك.',f4h:'قريبًا: توثيق وفرص',f4p:'توثيق المهارات من فريق وهج، وفرص من شركات موثّقة.',joinH:'ابدأ،<br>واجعل <em>موهبتك</em> تُرى.',introH:'اكتشف أعمال المبدعين',introP:'أعمال أصلية من أصحاب المواهب في وهج. انضم وانشر عملك.',introSigned:'أحدث الأعمال',foot:'© 2026 وهج',
  empty:'لا توجد أعمال منشورة بعد. كن أول من ينشر!',emptyBtn:'انشر أول عمل',err:'تعذّر تحميل الأعمال.',retry:'إعادة المحاولة',end:'وصلت إلى النهاية',addWork:'أضف عملًا',myProfile:'ملفي الشخصي'},
 en:{aboutH:'Let your work<br>speak for you',aboutP1:'WAHAJ is a community for <mark>creators</mark> and <mark class="p">skilled people</mark> across the Gulf. Show your original work, back your skills with real evidence, and get found for what you make.',aboutP2:'Calligrapher, photographer, developer, designer, writer… your degree matters less than <mark>what you can actually do</mark>.',areYou:'Are you…',q1:'…talented, but not sure where to show it?',a1:'Create your profile for free and upload your work: images, video, audio, PDFs or text. Every piece you publish builds a record of your skill.',q2:'…wanting your work to speak louder than your degree?',a2:'Link each skill to your work and collect recommendations and reviews from people you worked with. Your WAHAJ profile link becomes your CV.',q3:'…looking for talent for your project or company?',a3:'Search talent by skill, save candidates, post opportunities and receive applications in one place.',stepsH:'How WAHAJ works',st1:'Skill',st1p:'Pick what you master',st2:'Original work',st2p:'Publish what you made',st3:'Evidence',st3p:'Recommendations and reviews',st4:'Opportunity',st4p:'People and companies find you',joinP:'Free to join. Ages 18+.',login:'Log in',join:'Join',join2:'Join the community',more:'Show more',explore:'Browse work',kick:'A creative & professional community',hero:'Every talent<br>has a <em>spark</em>',heroP:'WAHAJ is where you show what you can actually do: your original work and skills, so people discover you by what you make — whatever your degree or background.',hc1:'Calligraphy',hc2:'Photography',hc3:'Code',latest:'Explore',seeAll:'See all',s1h:'How WAHAJ works',f1h:'A profile that’s yours',f1p:'Your photo, bio, skills and level for each skill, on one page.',f2h:'Publish your work',f2p:'Upload original work of any kind; it shows on the home page and in Explore.',f3h:'Connect & follow',f3p:'Follow creators, send private messages, and control who can message you.',f4h:'Coming soon: verification & opportunities',f4p:'Skill verification by the WAHAJ team, and opportunities from verified companies.',joinH:'Start, and let<br>your <em>talent</em> be seen.',introH:'Discover creators’ work',introP:'Original work from talented people on WAHAJ. Join and share yours.',introSigned:'Latest work',foot:'© 2026 WAHAJ',
  empty:'No works published yet. Be the first!',emptyBtn:'Publish the first work',err:'Couldn’t load works.',retry:'Try again',end:'You’re all caught up',addWork:'Add work',myProfile:'My profile'}};
let L=(()=>{try{return localStorage.getItem('wj_lang')||'ar'}catch{return 'ar'}})();
if(L!=='ar'&&L!=='en')L='ar';
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const cfg=window.WAHAJ_CONFIG||{};
const ok=window.supabase&&cfg.supabaseUrl&&!cfg.supabaseUrl.includes('YOUR-PROJECT');
const sb=ok?window.supabase.createClient(cfg.supabaseUrl,cfg.supabaseAnonKey,{auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:false}}):null;
const avatarUrl=k=>k?`${cfg.supabaseUrl}/storage/v1/object/public/avatars/${k.split('/').map(encodeURIComponent).join('/')}`:'';
let viewer=null,items=[],page=0,done=false,loading=false,failed=false;const PAGE=12;
const feed=document.getElementById('feed'),state=document.getElementById('feedState');

function card(w){const o=w.profiles||{};const name=o.display_name||o.username||'';
 const av=o.avatar_key?`<img class="av2" src="${esc(avatarUrl(o.avatar_key))}" alt="" loading="lazy">`:`<span class="av2" aria-hidden="true">${esc((name||'?')[0])}</span>`;
 const ar=w.image_w&&w.image_h?`aspect-ratio:${+w.image_w}/${+w.image_h};`:'',bg=/^#[0-9a-f]{6}$/.test(w.image_color||'')?`background:${w.image_color}`:'';
 const body=w.url?`<div class="ph" style="${ar}${bg}"><img class="w" src="${esc(w.url)}" alt="${esc(w.title)}" loading="lazy" decoding="async" draggable="false"${w.image_w&&w.image_h?` width="${+w.image_w}" height="${+w.image_h}"`:''}></div>`
  :`<div class="tx" dir="auto">${esc(w.title)}${w.description?`<div style="font-weight:400;font-size:.9em;color:#737373;margin-top:6px">${esc(String(w.description).slice(0,180))}</div>`:''}</div>`;
 return `<a class="card" href="/app.html?w=${encodeURIComponent(w.id)}">${body}<span class="meta">${av}<span class="t"><b dir="auto">${esc(w.title)}</b><small dir="auto">${esc(name)}</small></span></span></a>`}

function paintState(){const t=T[L];feed.setAttribute('aria-busy',loading?'true':'false');
 if(loading){state.innerHTML='<span class="spin" role="status" aria-label="…"></span>';const mb=document.getElementById('moreBtn');if(mb)mb.hidden=true;return}
 if(failed){state.innerHTML=`<p role="alert">${t.err}</p><button class="btn" id="retry" type="button">${t.retry}</button>`;document.getElementById('retry').onclick=load;return}
 if(!items.length){state.innerHTML=`<p>${t.empty}</p><a class="btn p" href="${viewer?'/app.html?new=1':'/app.html?signup=1'}">${t.emptyBtn}</a>`;return}
 state.innerHTML='';const mb=document.getElementById('moreBtn');if(mb){mb.hidden=done||!items.length;mb.textContent=t.more}}

async function load(){if(!sb||loading||done)return;loading=true;failed=false;paintState();
 try{const from=page*PAGE;
  let{data,error}=await sb.from('works').select('id,title,description,image_path,thumb_path,image_w,image_h,image_color,created_at,profiles!works_owner_id_fkey(username,display_name,avatar_key)').eq('visibility','public').eq('status','published').order('created_at',{ascending:false}).range(from,from+PAGE-1);
  if(error&&(error.code==='42703'||/column|schema cache/i.test(error.message||'')))({data,error}=await sb.from('works').select('id,title,description,image_path,created_at,profiles!works_owner_id_fkey(username,display_name,avatar_key)').eq('visibility','public').order('created_at',{ascending:false}).range(from,from+PAGE-1));
  if(error)throw error;
  const paths=data.filter(w=>w.image_path).map(w=>w.thumb_path||w.image_path);let map={};
  if(paths.length){const{data:signed}=await sb.storage.from('works').createSignedUrls(paths,3600);map=Object.fromEntries((signed||[]).filter(x=>x.signedUrl).map(x=>[x.path,x.signedUrl]))}
  const fresh=data.map(w=>({...w,url:w.image_path?(map[w.thumb_path]||map[w.image_path]):null})).filter(w=>!w.image_path||w.url);
  items=items.concat(fresh);feed.insertAdjacentHTML('beforeend',fresh.map(card).join(''));
  page++;if(data.length<PAGE)done=true}
 catch{failed=true}
 loading=false;paintState()}

function render(){const t=T[L];document.documentElement.lang=L;document.documentElement.dir=L=='ar'?'rtl':'ltr';
 document.querySelectorAll('[data-t]').forEach(e=>{if(t[e.dataset.t])e.textContent=t[e.dataset.t]});document.querySelectorAll('[data-h]').forEach(e=>e.innerHTML=t[e.dataset.h]);
 document.querySelector('#lang .lc').textContent=L=='ar'?'EN':'ع';applyViewer();paintState()}

function applyViewer(){if(!viewer)return;const t=T[L],acts=document.querySelector('.top .acts');if(!acts)return;
 const name=esc(viewer.display_name||viewer.username||''),lb=document.getElementById('lang');
 const av=viewer.avatar_key?`<img class="av2" src="${esc(avatarUrl(viewer.avatar_key))}" alt="">`:`<span class="mono" aria-hidden="true">${esc((viewer.display_name||'?')[0])}</span>`;
 acts.innerHTML=`<a class="btn p add" href="/app.html?new=1" aria-label="${t.addWork}">＋<span class="lbl">&nbsp;${t.addWork}</span></a><a class="btn me" href="/app.html?me=1" aria-label="${t.myProfile}: ${name}">${av}<span class="nm">${name}</span></a>`;
 if(lb)acts.appendChild(lb);document.body.classList.add('signed');
 document.querySelectorAll('[data-t="join2"]').forEach(a=>{a.href='/app.html?new=1';a.textContent=t.addWork})}

document.getElementById('lang').onclick=()=>{L=L=='ar'?'en':'ar';try{localStorage.setItem('wj_lang',L)}catch{};render()};
render();
if(!sb){loading=false;failed=true;paintState()}
else{
 document.getElementById('moreBtn').onclick=load;
 load();
 sb.auth.getSession().then(async({data})=>{if(!data.session)return;location.replace('/app.html');return;
  const{data:p}=await sb.from('profiles').select('username,display_name,avatar_key').eq('id',data.session.user.id).maybeSingle();
  if(p){viewer=p;render()}}).catch(()=>{});
}

// Scroll reveal + hero parallax (owner 2026-12-13: "كل ما انزل يظهرون واحس بالتمريرة"); off for reduced motion.
(function(){
  if (!('IntersectionObserver' in window) || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  document.documentElement.classList.add('js-rv');
  const io = new IntersectionObserver(es => es.forEach(e => { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } }), { rootMargin: '0px 0px -8% 0px', threshold: 0.12 });
  const mark = (el, i) => { if (el.classList.contains('rv')) return; el.classList.add('rv'); el.style.setProperty('--d', Math.min(i, 6) * 90 + 'ms'); io.observe(el); };
  const SEL = '.about .ab-tx,.about .ab-art,.ay-l,.areyou details,.steps h2,.steps li,.shead,#feed .card,.art-join h2,.art-join p,.art-join .btn,.jn-art';
  const scan = root => { const groups = new Map(); root.querySelectorAll(SEL).forEach(el => { const k = el.parentElement; const n = groups.get(k) || 0; groups.set(k, n + 1); mark(el, n); }); };
  const start = () => { scan(document); new MutationObserver(ms => ms.forEach(m => m.addedNodes.forEach(n => { if (n.nodeType === 1) { if (n.matches && n.matches(SEL)) mark(n, 0); scan(n); } }))).observe(document.body, { childList: true, subtree: true }); };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
  const px = [...document.querySelectorAll('.col-s,.col-e,.hills,.jn-art')]; let tick = false;
  addEventListener('scroll', () => { if (tick) return; tick = true; requestAnimationFrame(() => { const y = scrollY; px.forEach((el, i) => el.style.setProperty('--py', (el.classList.contains('jn-art') ? -Math.max(0, (el.getBoundingClientRect().top - innerHeight) * -0.08) : y * [0.22, 0.32, 0.12][i % 3]) + 'px')); tick = false; }); }, { passive: true });
})();
