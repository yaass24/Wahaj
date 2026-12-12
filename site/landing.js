// One home: signed-in people go straight to the app (feed + bottom tab bar); this page is for visitors.
(function(){try{for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);if(/^sb-.+-auth-token$/.test(k)&&localStorage.getItem(k)){location.replace('/app.html');return}}}catch{}})();
// WAHAJ home: a Pinterest-style feed of real public works (no sample/fake content).
const T={
 ar:{login:'دخول',join:'انضم',join2:'انضم إلى المجتمع',more:'عرض المزيد',explore:'تصفّح الأعمال',kick:'مجتمع إبداعي ومهني',hero:'لكل موهبة<br><em>وهج</em>',heroP:'وهج مساحة تعرض فيها ما تتقنه فعلًا: أعمالك الأصلية ومهاراتك، ويكتشفك الناس من خلال ما تنجزه — بغض النظر عن شهادتك أو خبرتك.',hc1:'خط عربي',hc2:'تصوير',hc3:'برمجة',latest:'اكتشف',seeAll:'عرض الكل',s1h:'كيف يعمل وهج',f1h:'ملف يشبهك',f1p:'صورتك ونبذتك ومهاراتك ومستواك في كل مهارة، في صفحة واحدة.',f2h:'انشر أعمالك',f2p:'ارفع أعمالك الأصلية بكل أنواعها، وتظهر للناس في الصفحة الرئيسية والاستكشاف.',f3h:'تواصل وتابِع',f3p:'تابع المبدعين، وراسلهم برسائل خاصة، وتحكّم بمن يراسلك.',f4h:'قريبًا: توثيق وفرص',f4p:'توثيق المهارات من فريق وهج، وفرص من شركات موثّقة.',joinH:'ابدأ،<br>واجعل <em>موهبتك</em> تُرى.',introH:'اكتشف أعمال المبدعين',introP:'أعمال أصلية من أصحاب المواهب في وهج. انضم وانشر عملك.',introSigned:'أحدث الأعمال',foot:'© 2026 وهج',
  empty:'لا توجد أعمال منشورة بعد. كن أول من ينشر!',emptyBtn:'انشر أول عمل',err:'تعذّر تحميل الأعمال.',retry:'إعادة المحاولة',end:'وصلت إلى النهاية',addWork:'أضف عملًا',myProfile:'ملفي الشخصي'},
 en:{login:'Log in',join:'Join',join2:'Join the community',more:'Show more',explore:'Browse work',kick:'A creative & professional community',hero:'Every talent<br>has a <em>spark</em>',heroP:'WAHAJ is where you show what you can actually do: your original work and skills, so people discover you by what you make — whatever your degree or background.',hc1:'Calligraphy',hc2:'Photography',hc3:'Code',latest:'Explore',seeAll:'See all',s1h:'How WAHAJ works',f1h:'A profile that’s yours',f1p:'Your photo, bio, skills and level for each skill, on one page.',f2h:'Publish your work',f2p:'Upload original work of any kind; it shows on the home page and in Explore.',f3h:'Connect & follow',f3p:'Follow creators, send private messages, and control who can message you.',f4h:'Coming soon: verification & opportunities',f4p:'Skill verification by the WAHAJ team, and opportunities from verified companies.',joinH:'Start, and let<br>your <em>talent</em> be seen.',introH:'Discover creators’ work',introP:'Original work from talented people on WAHAJ. Join and share yours.',introSigned:'Latest work',foot:'© 2026 WAHAJ',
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
