// One home: signed-in people go straight to the app (feed + bottom tab bar); this page is for visitors.
(function(){try{for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);if(/^sb-.+-auth-token$/.test(k)&&localStorage.getItem(k)){location.replace('/app.html');return}}}catch{}})();
// WAHAJ home: a Pinterest-style feed of real public works (no sample/fake content).
const T={
 ar:{skip:'تخطَّ إلى المحتوى',navWork:'الأعمال',navTalent:'المواهب',navOpps:'الفرص',login:'تسجيل الدخول',join:'انضم',join2:'انضم مجانًا',explore:'تصفّح الأعمال',
  kick:'مجتمع إبداعي ومهني',hero:'لكل موهبة <em>وهج</em>',heroAlt:'Every talent has a spark',
  heroP:'اعرض أعمالك الأصلية، واربط مهاراتك بأدلة حقيقية، ودع الناس والشركات يكتشفونك بما تنجزه فعلًا.',
  pr1:'أعمال أصلية موثّقة',pr2:'مهارات بأدلة وتوصيات',pr3:'فرص من شركات موثّقة',
  catsH:'تصفّح حسب المجال',all:'الكل',latest:'أحدث الأعمال',seeAll:'عرض الكل',
  talentH:'مواهب في وهج',talentP:'ملفات مهنية تعرض المهارة بالعمل لا بالكلام.',open:'متاح للفرص',
  stepsH:'كيف يعمل وهج',st1:'مهارة',st1p:'اختر ما تتقنه وحدّد مستواك.',st2:'عمل أصلي',st2p:'انشر ما أنجزته بكل أنواعه.',st3:'دليل',st3p:'اجمع التوصيات والمراجعات والتوثيق.',st4:'فرصة',st4p:'يكتشفك الناس والشركات الموثّقة.',
  oppsH:'فرص مهنية',oppsP:'تنشرها شركات موثّقة فقط، وتتقدّم لها من ملفك مباشرة.',noOpps:'لا توجد فرص منشورة الآن. تابع وهج لتصلك الجديدة.',noTalent:'ستظهر هنا ملفات المواهب قريبًا.',
  ot_employment:'وظيفة',ot_freelance:'عمل حر',ot_collaboration:'تعاون',ot_volunteering:'تطوع',ot_competition:'مسابقة',remote:'عن بُعد',
  joinH:'ابدأ اليوم، ودع <em>موهبتك</em> تُرى.',joinP:'التسجيل مجاني للأعمار 18 سنة فأكثر.',
  terms:'شروط الاستخدام',privacy:'الخصوصية',guide:'إرشادات المجتمع',help:'المساعدة والدعم',safety:'سلامة الأطفال',delAcc:'حذف الحساب',foot:'© 2026 وهج',
  more:'عرض المزيد',empty:'لا توجد أعمال منشورة في هذا المجال بعد.',emptyBtn:'انشر أول عمل',err:'تعذّر تحميل الأعمال. تحقّق من اتصالك.',retry:'إعادة المحاولة',addWork:'أضف عملًا',myProfile:'ملفي الشخصي'},
 en:{skip:'Skip to content',navWork:'Work',navTalent:'Talent',navOpps:'Opportunities',login:'Log in',join:'Join',join2:'Join for free',explore:'Browse work',
  kick:'A creative and professional community',hero:'Every talent has a <em>spark</em>',heroAlt:'لكل موهبة وهج',
  heroP:'Show your original work, back your skills with real evidence, and let people and companies discover you by what you actually make.',
  pr1:'Verified original work',pr2:'Skills backed by evidence',pr3:'Opportunities from verified companies',
  catsH:'Browse by field',all:'All',latest:'Latest work',seeAll:'See all',
  talentH:'Talent on WAHAJ',talentP:'Professional profiles that prove skill through work.',open:'Open to opportunities',
  stepsH:'How WAHAJ works',st1:'Skill',st1p:'Choose what you master and set your level.',st2:'Original work',st2p:'Publish what you made, in any medium.',st3:'Evidence',st3p:'Collect recommendations, reviews and verification.',st4:'Opportunity',st4p:'Get discovered by people and verified companies.',
  oppsH:'Opportunities',oppsP:'Published by verified companies only. Apply straight from your profile.',noOpps:'No open opportunities right now. Check back soon.',noTalent:'Talent profiles will appear here soon.',
  ot_employment:'Job',ot_freelance:'Freelance',ot_collaboration:'Collaboration',ot_volunteering:'Volunteering',ot_competition:'Competition',remote:'Remote',
  joinH:'Start today, and let your <em>talent</em> be seen.',joinP:'Free to join. Ages 18 and over.',
  terms:'Terms of use',privacy:'Privacy',guide:'Community guidelines',help:'Help & support',safety:'Child safety',delAcc:'Delete account',foot:'© 2026 WAHAJ',
  more:'Show more',empty:'No work published in this field yet.',emptyBtn:'Publish the first work',err:'Couldn’t load work. Check your connection.',retry:'Try again',addWork:'Add work',myProfile:'My profile'}};
let L=(()=>{try{return localStorage.getItem('wj_lang')||'ar'}catch{return 'ar'}})();
if(L!=='ar'&&L!=='en')L='ar';
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const $=id=>document.getElementById(id);
const cfg=window.WAHAJ_CONFIG||{};
const ok=window.supabase&&cfg.supabaseUrl&&!cfg.supabaseUrl.includes('YOUR-PROJECT');
const sb=ok?window.supabase.createClient(cfg.supabaseUrl,cfg.supabaseAnonKey,{auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:false}}):null;
const avatarUrl=k=>k?`${cfg.supabaseUrl}/storage/v1/object/public/avatars/${k.split('/').map(encodeURIComponent).join('/')}`:'';
const av=(p,cls='av2')=>p&&p.avatar_key?`<img class="${cls}" src="${esc(avatarUrl(p.avatar_key))}" alt="" loading="lazy" width="48" height="48">`:`<span class="${cls}" aria-hidden="true">${esc(((p&&(p.display_name||p.username))||'?')[0])}</span>`;
let items=[],page=0,done=false,loading=false,failed=false,cat='',cats=[],talent=null,opps=null,mosaicDone=false;const PAGE=12;
const feed=$('feed'),state=$('feedState');
const SEL='id,title,description,image_path,thumb_path,image_w,image_h,image_color,created_at,category_id,profiles!works_owner_id_fkey(username,display_name,avatar_key)';

function card(w){const o=w.profiles||{};const name=o.display_name||o.username||'';
 const ar=w.image_w&&w.image_h?`aspect-ratio:${+w.image_w}/${+w.image_h};`:'',bg=/^#[0-9a-f]{6}$/.test(w.image_color||'')?`background:${w.image_color}`:'';
 const body=w.url?`<span class="ph" style="${ar}${bg}"><img class="w" src="${esc(w.url)}" alt="${esc(w.title)}" loading="lazy" decoding="async" draggable="false"${w.image_w&&w.image_h?` width="${+w.image_w}" height="${+w.image_h}"`:''}></span>`
  :`<span class="tx" dir="auto">${esc(w.title)}${w.description?`<small>${esc(String(w.description).slice(0,180))}</small>`:''}</span>`;
 return `<a class="card" href="/app.html?w=${encodeURIComponent(w.id)}">${body}<span class="meta">${av(o)}<span class="t"><b dir="auto">${esc(w.title)}</b><small dir="auto">${esc(name)}</small></span></span></a>`}

function skeleton(){feed.innerHTML=[1.25,.8,1,1.4,.9,1.1,1.3,.75].map(r=>`<span class="sk" style="aspect-ratio:1/${r}" aria-hidden="true"></span>`).join('')}
function paintState(){const t=T[L];feed.setAttribute('aria-busy',loading?'true':'false');const mb=$('moreBtn');
 if(loading){state.innerHTML=items.length?'<span class="spin" role="status" aria-label="…"></span>':'';if(mb)mb.hidden=true;return}
 if(failed){state.innerHTML=`<p role="alert">${t.err}</p><button class="btn" id="retry" type="button">${t.retry}</button>`;$('retry').onclick=()=>{failed=false;load()};return}
 if(!items.length){state.innerHTML=`<p>${t.empty}</p><a class="btn p" href="/app.html?signup=1">${t.emptyBtn}</a>`;if(mb)mb.hidden=true;return}
 state.innerHTML='';if(mb){mb.hidden=done;mb.textContent=t.more}}

function mosaic(list){if(mosaicDone)return;const imgs=list.filter(w=>w.url).slice(0,4);if(!imgs.length)return;mosaicDone=true;const m=$('mosaic');const cells=[...m.children];
 imgs.forEach((w,i)=>{const a=document.createElement('a');a.href='/app.html?w='+encodeURIComponent(w.id);a.setAttribute('tabindex','-1');if(/^#[0-9a-f]{6}$/.test(w.image_color||''))a.style.background=w.image_color;a.innerHTML=`<img src="${esc(w.url)}" alt="" decoding="async" draggable="false">`;m.replaceChild(a,cells[i])})}

async function load(){if(!sb||loading||done)return;loading=true;failed=false;if(!items.length)skeleton();paintState();
 try{const from=page*PAGE;
  let q=sb.from('works').select(SEL).eq('visibility','public').eq('status','published');if(cat)q=q.eq('category_id',cat);
  const{data,error}=await q.order('created_at',{ascending:false}).range(from,from+PAGE-1);
  if(error)throw error;
  const paths=data.filter(w=>w.image_path).map(w=>w.thumb_path||w.image_path);let map={};
  if(paths.length){const{data:signed}=await sb.storage.from('works').createSignedUrls(paths,3600);map=Object.fromEntries((signed||[]).filter(x=>x.signedUrl).map(x=>[x.path,x.signedUrl]))}
  const fresh=data.map(w=>({...w,url:w.image_path?(map[w.thumb_path]||map[w.image_path]):null})).filter(w=>!w.image_path||w.url);
  if(!items.length)feed.innerHTML='';
  items=items.concat(fresh);feed.insertAdjacentHTML('beforeend',fresh.map(card).join(''));mosaic(items);
  page++;if(data.length<PAGE)done=true}
 catch{failed=true;if(!items.length)feed.innerHTML=''}
 loading=false;paintState()}
function setCat(id){cat=id;items=[];page=0;done=false;load();document.querySelectorAll('#cats .chip').forEach(c=>{const on=c.dataset.cat===id;c.classList.toggle('v',on);c.setAttribute('aria-pressed',on)})}

function paintCats(){const box=$('cats');const t=T[L];
 box.innerHTML=`<button type="button" class="chip${cat?'':' v'}" data-cat="" aria-pressed="${!cat}">${t.all}</button>`+cats.map(c=>`<button type="button" class="chip${cat===c.id?' v':''}" data-cat="${esc(c.id)}" aria-pressed="${cat===c.id}">${esc(L==='ar'?c.name_ar:c.name_en)}</button>`).join('');
 box.querySelectorAll('.chip').forEach(b=>b.onclick=()=>setCat(b.dataset.cat))}
function paintTalent(){const t=T[L],ul=$('tl');if(talent===null){ul.innerHTML='<li><span class="spin" role="status" aria-label="…"></span></li>';return}
 ul.innerHTML=talent.length?talent.map(p=>`<li><a href="/app.html?u=${encodeURIComponent(p.username)}">${av(p)}<span><b dir="auto">${esc(p.display_name||p.username)}</b><small dir="auto">${esc(p.headline||'@'+p.username)}</small>${p.open_to_opportunities?`<small class="open">${t.open}</small>`:''}</span></a></li>`).join(''):`<li class="tl-empty">${t.noTalent}</li>`}
function paintOpps(){const t=T[L],ul=$('ol');if(opps===null){ul.innerHTML='<li><span class="spin" role="status" aria-label="…"></span></li>';return}
 ul.innerHTML=opps.length?opps.map(o=>{const c=o.profiles||{};return `<li><a href="/app.html?opp=${encodeURIComponent(o.id)}"><b dir="auto">${esc(o.title)}</b><span class="ty">${esc(t['ot_'+o.type]||o.type||'')}</span><small dir="auto">${esc(c.display_name||c.username||'')}${o.location?' · '+esc(o.location):''}</small></a></li>`}).join(''):`<li class="ol-empty">${t.noOpps}</li>`}

function render(){const t=T[L];document.documentElement.lang=L;document.documentElement.dir=L=='ar'?'rtl':'ltr';
 document.querySelectorAll('[data-t]').forEach(e=>{if(t[e.dataset.t]!=null)e.textContent=t[e.dataset.t]});document.querySelectorAll('[data-h]').forEach(e=>e.innerHTML=t[e.dataset.h]);
 const ha=document.querySelector('.hero-alt');if(ha){ha.lang=L==='ar'?'en':'ar';ha.dir=L==='ar'?'ltr':'rtl'}
 document.querySelector('#lang .lc').textContent=L=='ar'?'EN':'ع';paintCats();paintTalent();paintOpps();paintState()}

$('lang').onclick=()=>{L=L=='ar'?'en':'ar';try{localStorage.setItem('wj_lang',L)}catch{};render()};
render();
if(!sb){failed=true;talent=[];opps=[];render()}
else{
 $('moreBtn').onclick=load;
 load();
 try{sb.from('categories').select('id,name_ar,name_en').is('parent_id',null).eq('is_active',true).order('position').then(({data})=>{cats=data||[];paintCats()},()=>{})}catch{}
 sb.from('profiles').select('username,display_name,headline,avatar_key,open_to_opportunities').eq('account_type','individual').not('headline','is',null).order('created_at',{ascending:false}).limit(8)
  .then(({data})=>{talent=data||[];paintTalent()},()=>{talent=[];paintTalent()});
 sb.from('opportunities').select('id,title,type,location,profiles!opportunities_company_id_fkey(display_name,username)').eq('status','published').order('created_at',{ascending:false}).limit(4)
  .then(({data})=>{opps=data||[];paintOpps()},()=>{opps=[];paintOpps()});
 sb.auth.getSession().then(({data})=>{if(data.session)location.replace('/app.html')}).catch(()=>{});
}

/* Slide-like section entrance (respects reduced motion; without JS or IntersectionObserver everything stays visible) */
(function(){
 if(!('IntersectionObserver' in window)||matchMedia('(prefers-reduced-motion: reduce)').matches)return;
 const secs=[...document.querySelectorAll('main>section')];
 const io=new IntersectionObserver(es=>{for(const e of es)if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}},{threshold:.12,rootMargin:'0px 0px -8% 0px'});
 for(const s of secs){s.classList.add('sl');io.observe(s)}
})();
