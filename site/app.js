const I18N = {
  ar: {lang:'English', logout:'خروج', loading:'جارٍ التحميل…',
    welcome:'أهلًا بك!', welcomeSub:'سجّل دخولك أو أنشئ حسابًا', email:'البريد الإلكتروني', password:'كلمة المرور', login:'تسجيل الدخول',
    google:'المتابعة مع Google', or:'أو', noAccount:'ليس لديك حساب؟', createAccount:'إنشاء حساب', haveAccount:'لديك حساب؟', forgot:'نسيت كلمة المرور؟',
    signupTitle:'انضم إلى وهج', signupSub:'اعرض مهاراتك وأعمالك الأصلية', displayName:'الاسم', username:'اسم المستخدم', usernameHint:'أحرف إنجليزية صغيرة وأرقام و _ (3–30)',
    pwHint:'8 أحرف على الأقل', accountType:'نوع الحساب', individual:'فرد', company:'شركة', age:'أؤكد أن عمري 18 سنة أو أكثر', ageReq:'يجب تأكيد العمر للمتابعة',
    checkEmail:'أرسلنا رابط تأكيد إلى بريدك. افتحه ثم سجّل الدخول.', resetSent:'إن كان البريد مسجّلًا، ستصلك رسالة لإعادة تعيين كلمة المرور.', resetTitle:'إعادة تعيين كلمة المرور', send:'إرسال', back:'رجوع',
    newPw:'كلمة المرور الجديدة', savePw:'حفظ كلمة المرور', pwSaved:'تم تحديث كلمة المرور',
    onbTitle:'خطوة أخيرة', onbSub:'أكمل بيانات حسابك للمتابعة', continue:'متابعة',
    myProfile:'ملفي الشخصي', edit:'تعديل الملف', save:'حفظ', saved:'تم الحفظ', cancel:'إلغاء', bio:'نبذة', headline:'المسمى', open:'متاح للفرص',
    skills:'مهاراتي', addSkill:'أضف مهارة', skill:'المهارة', level:'المستوى (تقييم ذاتي)', beginner:'مبتدئ', intermediate:'متوسط', advanced:'متقدم', professional:'محترف',
    add:'إضافة', remove:'إزالة', noSkills:'لم تضف مهارات بعد. أضف مهارتك الأولى.', verified:'موثّقة', selfReported:'المستويات تقييم ذاتي من صاحب الملف.',
    shareLink:'رابط ملفك العام', copy:'نسخ الرابط', copied:'تم النسخ', publicProfile:'الملف العام', notFound:'لم يُعثر على هذا الملف.', home:'الرئيسية',
    openOpp:'متاح للفرص', companyNote:'حسابات الشركات تحتاج توثيقًا من الإدارة قبل نشر الفرص.',
    setup:'الموقع غير مربوط بقاعدة البيانات بعد. أضف رابط Supabase والمفتاح العام في config.js.',
    e_invalid_login:'البريد أو كلمة المرور غير صحيحة.', e_email_unconfirmed:'أكّد بريدك أولًا من الرسالة التي وصلتك.', e_username:'اسم المستخدم غير صالح.', e_taken:'اسم المستخدم مستخدم، جرّب غيره.',
    e_required:'هذا الحقل مطلوب.', e_email:'أدخل بريدًا صحيحًا.', e_pw:'كلمة المرور قصيرة.', e_dup_skill:'هذه المهارة مضافة مسبقًا.', e_network:'تعذّر الاتصال. تحقّق من الإنترنت وحاول مجددًا.', e_generic:'حدث خطأ غير متوقع. حاول مجددًا.', e_rate:'محاولات كثيرة. انتظر قليلًا ثم حاول.', e_google_off:'الدخول بـ Google غير مفعّل بعد. استخدم البريد الإلكتروني حاليًا.', e_captcha:'أكمل التحقق الأمني ثم حاول مجددًا.', captchaLabel:'تحقق أمني'},
  en: {lang:'العربية', logout:'Log out', loading:'Loading…',
    welcome:'Welcome!', welcomeSub:'Log in or create an account', email:'Email', password:'Password', login:'Log in',
    google:'Continue with Google', or:'or', noAccount:'No account?', createAccount:'Create account', haveAccount:'Have an account?', forgot:'Forgot password?',
    signupTitle:'Join WAHAJ', signupSub:'Show your skills and original work', displayName:'Name', username:'Username', usernameHint:'Lowercase letters, numbers and _ (3–30)',
    pwHint:'At least 8 characters', accountType:'Account type', individual:'Individual', company:'Company', age:'I confirm I am 18 or older', ageReq:'Age confirmation is required',
    checkEmail:'We sent a confirmation link to your email. Open it, then log in.', resetSent:'If that email is registered, you will receive a reset link.', resetTitle:'Reset password', send:'Send', back:'Back',
    newPw:'New password', savePw:'Save password', pwSaved:'Password updated',
    onbTitle:'One last step', onbSub:'Complete your account to continue', continue:'Continue',
    myProfile:'My profile', edit:'Edit profile', save:'Save', saved:'Saved', cancel:'Cancel', bio:'Bio', headline:'Headline', open:'Open to opportunities',
    skills:'My skills', addSkill:'Add a skill', skill:'Skill', level:'Level (self-reported)', beginner:'Beginner', intermediate:'Intermediate', advanced:'Advanced', professional:'Professional',
    add:'Add', remove:'Remove', noSkills:'No skills yet. Add your first one.', verified:'Verified', selfReported:'Levels are self-reported by the profile owner.',
    shareLink:'Your public profile link', copy:'Copy link', copied:'Copied', publicProfile:'Public profile', notFound:'Profile not found.', home:'Home',
    openOpp:'Open to opportunities', companyNote:'Company accounts need admin verification before publishing opportunities.',
    setup:'The site is not connected to the database yet. Add the Supabase URL and public key in config.js.',
    e_invalid_login:'Incorrect email or password.', e_email_unconfirmed:'Please confirm your email first.', e_username:'Invalid username.', e_taken:'That username is taken, try another.',
    e_required:'This field is required.', e_email:'Enter a valid email.', e_pw:'Password is too short.', e_dup_skill:'You already added this skill.', e_network:'Could not connect. Check your internet and try again.', e_generic:'Something went wrong. Please try again.', e_rate:'Too many attempts. Wait a moment and try again.', e_google_off:'Google sign-in is not enabled yet. Please use email for now.', e_captcha:'Please complete the security check and try again.', captchaLabel:'Security check'}
};
let L = localStorage.getItem('wj_lang') || 'ar';
const t = k => I18N[L][k] ?? k;
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const view = $('#view');
const USERNAME_RE = /^[a-z0-9_]{3,30}$/;

function applyLang(){ document.documentElement.lang = L; document.documentElement.dir = L === 'ar' ? 'rtl' : 'ltr'; $('#langBtn').textContent = t('lang'); $('#outBtn').textContent = t('logout'); }
function toast(msg, bad){ document.querySelectorAll('.toast').forEach(x => x.remove()); const d = document.createElement('div'); d.className = 'toast' + (bad ? ' bad' : ''); d.setAttribute('role', bad ? 'alert' : 'status'); d.textContent = msg; document.body.appendChild(d); setTimeout(() => d.remove(), 3500); }
function errMsg(e){
  const m = (e && (e.message || e.error_description || '')).toLowerCase();
  if (!navigator.onLine || m.includes('failed to fetch')) return t('e_network');
  if (m.includes('invalid login')) return t('e_invalid_login');
  if (m.includes('email not confirmed')) return t('e_email_unconfirmed');
  if (m.includes('profiles_username_key') || (e && e.code === '23505' && m.includes('username'))) return t('e_taken');
  if (m.includes('user_skills_active_uniq')) return t('e_dup_skill');
  if (m.includes('captcha')) return t('e_captcha');
  if (m.includes('provider is not enabled') || m.includes('unsupported provider')) return t('e_google_off');
  if (m.includes('rate limit') || m.includes('too many')) return t('e_rate');
  return t('e_generic');
}
async function busy(btn, fn){ const txt = btn.textContent; btn.disabled = true; btn.textContent = t('loading'); try { await fn(); } finally { btn.disabled = false; btn.textContent = txt; } }
function fieldError(input, msg){ input.setAttribute('aria-invalid', msg ? 'true' : 'false'); let s = input.parentElement.querySelector('.err'); if (!s){ s = document.createElement('span'); s.className = 'err'; s.id = input.id + '-err'; input.parentElement.appendChild(s); input.setAttribute('aria-describedby', s.id); } s.textContent = msg || ''; return !msg; }

// ---------- Supabase ----------
const cfg = window.WAHAJ_CONFIG || {};
const libLoaded = typeof window.supabase !== 'undefined';
const configured = cfg.supabaseUrl && cfg.supabaseAnonKey && !cfg.supabaseUrl.includes('YOUR-PROJECT');
const sb = configured && libLoaded ? supabase.createClient(cfg.supabaseUrl, cfg.supabaseAnonKey, { auth: { persistSession: true, detectSessionInUrl: true, flowType: 'pkce' } }) : null;
let session = null, me = null, skillCatalog = null;

// ---------- Bot protection: Cloudflare Turnstile (verified server-side by Supabase Auth) ----------
const captchaKey = (cfg.turnstileSiteKey || '').trim();
let captchaLib = null, captchaId = null;
function loadCaptchaLib(){
  if (!captchaKey) return Promise.resolve(null);
  if (captchaLib) return captchaLib;
  captchaLib = new Promise((res, rej) => {
    const s = document.createElement('script');
    s.src = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';
    s.async = true; s.onload = () => res(window.turnstile); s.onerror = () => { captchaLib = null; rej(new Error('failed to fetch')); };
    document.head.appendChild(s);
  });
  return captchaLib;
}
async function mountCaptcha(form){
  captchaId = null;
  if (!captchaKey) return;
  const box = document.createElement('div');
  box.className = 'captcha'; box.setAttribute('aria-label', t('captchaLabel'));
  form.insertBefore(box, form.querySelector('.btn.p'));
  try { const ts = await loadCaptchaLib(); if (document.body.contains(box)) captchaId = ts.render(box, { sitekey: captchaKey, language: L, theme: 'light', size: 'flexible' }); }
  catch (e) { toast(t('e_network'), true); }
}
// Returns a single-use token, or null if the check is not complete. When no site key is configured, returns undefined (no captcha).
function captchaToken(){
  if (!captchaKey) return undefined;
  const tk = captchaId !== null && window.turnstile ? window.turnstile.getResponse(captchaId) : '';
  if (!tk) { toast(t('e_captcha'), true); return null; }
  return tk;
}
function resetCaptcha(){ if (captchaKey && captchaId !== null && window.turnstile) window.turnstile.reset(captchaId); }

async function loadMe(){
  const { data, error } = await sb.from('profiles').select('id,username,display_name,bio,headline,open_to_opportunities,account_type').eq('id', session.user.id).single();
  if (error) throw error;
  let priv = await sb.rpc('get_my_account'); // private fields: owner-only
  if (priv.error && (priv.error.code === 'PGRST202' || /get_my_account/.test(priv.error.message || ''))) {
    // database not yet patched with migration 0005: read the field the old way
    const old = await sb.from('profiles').select('age_confirmed_at').eq('id', session.user.id).single();
    priv = { data: old.data ? [old.data] : [], error: old.error };
  }
  if (priv.error) throw priv.error;
  me = { ...data, ...((priv.data && priv.data[0]) || {}) };
}

// ---------- Views ----------
function vSetup(){ view.innerHTML = `<div class="banner bad" role="alert">${esc(t('setup'))}</div>`; }

function vLogin(note){
  view.innerHTML = `<h1>${t('welcome')}</h1><p class="sub">${t('welcomeSub')}</p>${note ? `<div class="banner" role="status">${esc(note)}</div>` : ''}
  <form id="f" novalidate>
    <label class="f">${t('email')}<input id="email" type="email" autocomplete="email" dir="ltr" required></label>
    <label class="f">${t('password')}<input id="pw" type="password" autocomplete="current-password" dir="ltr" required></label>
    <button class="btn p" id="go">${t('login')}</button>
  </form>
  <div class="center"><button class="link" id="forgot" type="button">${t('forgot')}</button></div>
  <div class="or">${t('or')}</div>
  <button class="btn" id="google" type="button">${googleSvg()}<span>${t('google')}</span></button>
  <p class="center">${t('noAccount')} <button class="link" id="toSignup" type="button">${t('createAccount')}</button></p>`;
  $('#toSignup').onclick = () => vSignup();
  $('#forgot').onclick = () => vReset();
  $('#google').onclick = () => busy($('#google'), async () => { const { error } = await sb.auth.signInWithOAuth({ provider: 'google', options: { redirectTo: location.origin + '/app.html' } }); if (error) toast(errMsg(error), true); });
  $('#f').onsubmit = e => { e.preventDefault(); const em = $('#email'), pw = $('#pw');
    const ok = fieldError(em, /\S+@\S+\.\S+/.test(em.value) ? '' : t('e_email')) & fieldError(pw, pw.value ? '' : t('e_required'));
    if (!ok) return;
    const captcha = captchaToken(); if (captcha === null) return;
    busy($('#go'), async () => { const { error } = await sb.auth.signInWithPassword({ email: em.value.trim(), password: pw.value, options: { captchaToken: captcha } }); if (error) { resetCaptcha(); toast(errMsg(error), true); } });
  };
  mountCaptcha($('#f'));
}

function vSignup(){
  view.innerHTML = `<h1>${t('signupTitle')}</h1><p class="sub">${t('signupSub')}</p>
  <button class="btn" id="google" type="button">${googleSvg()}<span>${t('google')}</span></button>
  <div class="or">${t('or')}</div>
  <form id="f" novalidate>
    <fieldset style="border:0"><legend style="font-size:14px;font-weight:500">${t('accountType')}</legend>
      <div class="seg"><label><input type="radio" name="acct" value="individual" checked>${t('individual')}</label><label><input type="radio" name="acct" value="company">${t('company')}</label></div></fieldset>
    <label class="f">${t('displayName')}<input id="dn" autocomplete="name" maxlength="80" required></label>
    <label class="f">${t('username')}<input id="un" dir="ltr" autocomplete="username" maxlength="30" required><span class="hint">${t('usernameHint')}</span></label>
    <label class="f">${t('email')}<input id="email" type="email" dir="ltr" autocomplete="email" required></label>
    <label class="f">${t('password')}<input id="pw" type="password" dir="ltr" autocomplete="new-password" minlength="8" required><span class="hint">${t('pwHint')}</span></label>
    <label class="check"><input type="checkbox" id="age"><span>${t('age')}</span></label>
    <button class="btn p" id="go">${t('createAccount')}</button>
  </form>
  <p class="center">${t('haveAccount')} <button class="link" id="toLogin" type="button">${t('login')}</button></p>`;
  $('#toLogin').onclick = () => vLogin();
  $('#google').onclick = () => busy($('#google'), async () => { const { error } = await sb.auth.signInWithOAuth({ provider: 'google', options: { redirectTo: location.origin + '/app.html' } }); if (error) toast(errMsg(error), true); });
  $('#un').oninput = e => { e.target.value = e.target.value.toLowerCase(); };
  $('#f').onsubmit = e => { e.preventDefault();
    const dn = $('#dn'), un = $('#un'), em = $('#email'), pw = $('#pw'), age = $('#age');
    let ok = fieldError(dn, dn.value.trim() ? '' : t('e_required'));
    ok = fieldError(un, USERNAME_RE.test(un.value) ? '' : t('e_username')) && ok;
    ok = fieldError(em, /\S+@\S+\.\S+/.test(em.value) ? '' : t('e_email')) && ok;
    ok = fieldError(pw, pw.value.length >= 8 ? '' : t('e_pw')) && ok;
    if (!age.checked){ toast(t('ageReq'), true); age.focus(); ok = false; }
    if (!ok) return;
    const captcha = captchaToken(); if (captcha === null) return;
    busy($('#go'), async () => {
      const { error } = await sb.auth.signUp({ email: em.value.trim(), password: pw.value, options: { captchaToken: captcha, emailRedirectTo: location.origin + '/app.html',
        data: { age_confirmed: true, account_type: document.querySelector('[name=acct]:checked').value, username: un.value, display_name: dn.value.trim(), locale: L } } });
      if (error) { resetCaptcha(); return toast(errMsg(error), true); }
      vLogin(t('checkEmail'));
    });
  };
  mountCaptcha($('#f'));
}

function vReset(){
  view.innerHTML = `<h1>${t('resetTitle')}</h1><p class="sub"></p><form id="f" novalidate><label class="f">${t('email')}<input id="email" type="email" dir="ltr" autocomplete="email" required></label><button class="btn p" id="go">${t('send')}</button></form><div class="center"><button class="link" id="back" type="button">${t('back')}</button></div>`;
  $('#back').onclick = () => vLogin();
  $('#f').onsubmit = e => { e.preventDefault(); const em = $('#email'); if (!fieldError(em, /\S+@\S+\.\S+/.test(em.value) ? '' : t('e_email'))) return;
    const captcha = captchaToken(); if (captcha === null) return;
    busy($('#go'), async () => {
      const { error } = await sb.auth.resetPasswordForEmail(em.value.trim(), { redirectTo: location.origin + '/app.html', captchaToken: captcha });
      if (error && /captcha/i.test(error.message || '')) { resetCaptcha(); return toast(t('e_captcha'), true); }
      vLogin(t('resetSent')); }); }; // same message either way: no account enumeration
  mountCaptcha($('#f'));
}

function vNewPassword(){
  view.innerHTML = `<h1>${t('resetTitle')}</h1><form id="f" novalidate><label class="f">${t('newPw')}<input id="pw" type="password" dir="ltr" autocomplete="new-password" minlength="8"><span class="hint">${t('pwHint')}</span></label><button class="btn p" id="go">${t('savePw')}</button></form>`;
  $('#f').onsubmit = e => { e.preventDefault(); const pw = $('#pw'); if (!fieldError(pw, pw.value.length >= 8 ? '' : t('e_pw'))) return;
    busy($('#go'), async () => { const { error } = await sb.auth.updateUser({ password: pw.value }); if (error) return toast(errMsg(error), true); toast(t('pwSaved')); route(); }); };
}

function vOnboarding(){
  const suggested = (me.username || '').startsWith('user_') ? '' : me.username;
  view.innerHTML = `<h1>${t('onbTitle')}</h1><p class="sub">${t('onbSub')}</p><form id="f" novalidate>
    <fieldset style="border:0"><legend style="font-size:14px;font-weight:500">${t('accountType')}</legend>
      <div class="seg"><label><input type="radio" name="acct" value="individual" checked>${t('individual')}</label><label><input type="radio" name="acct" value="company">${t('company')}</label></div></fieldset>
    <label class="f">${t('displayName')}<input id="dn" maxlength="80" value="${esc(me.display_name)}"></label>
    <label class="f">${t('username')}<input id="un" dir="ltr" maxlength="30" value="${esc(suggested)}"><span class="hint">${t('usernameHint')}</span></label>
    <label class="check"><input type="checkbox" id="age"><span>${t('age')}</span></label>
    <button class="btn p" id="go">${t('continue')}</button></form>`;
  $('#un').oninput = e => { e.target.value = e.target.value.toLowerCase(); };
  $('#f').onsubmit = e => { e.preventDefault(); const dn = $('#dn'), un = $('#un');
    let ok = fieldError(dn, dn.value.trim() ? '' : t('e_required')); ok = fieldError(un, USERNAME_RE.test(un.value) ? '' : t('e_username')) && ok;
    if (!$('#age').checked){ toast(t('ageReq'), true); ok = false; }
    if (!ok) return;
    busy($('#go'), async () => {
      const upd = await sb.from('profiles').update({ display_name: dn.value.trim(), username: un.value }).eq('id', me.id);
      if (upd.error) return toast(errMsg(upd.error), true);
      const { error } = await sb.rpc('confirm_age_and_account_type', { is_adult: true, acct: document.querySelector('[name=acct]:checked').value });
      if (error) return toast(errMsg(error), true);
      await loadMe(); vMe();
    });
  };
}

async function loadSkills(userId){
  const { data, error } = await sb.from('user_skills').select('id,level,verification_status,skills(name_ar,name_en)').eq('user_id', userId).is('archived_at', null).order('created_at');
  if (error) throw error; return data;
}
const skillName = s => L === 'ar' ? s.name_ar : s.name_en;

async function vMe(){
  view.innerHTML = '<div class="spinner" role="status"></div>';
  let skills = [];
  try { skills = me.account_type === 'individual' ? await loadSkills(me.id) : []; } catch (e) { toast(errMsg(e), true); }
  const link = location.origin + '/app.html?u=' + encodeURIComponent(me.username);
  view.innerHTML = `
    <div class="profile-head"><div class="av" aria-hidden="true">${esc((me.display_name || '?')[0])}</div>
      <div><h1 style="margin:0">${esc(me.display_name)}</h1><div class="muted" dir="ltr" style="text-align:start">@${esc(me.username)}</div></div></div>
    ${me.headline ? `<p>${esc(me.headline)}</p>` : ''}${me.bio ? `<p class="muted" style="margin-top:6px" dir="auto">${esc(me.bio)}</p>` : ''}
    ${me.open_to_opportunities ? `<p class="chip v" style="margin-top:10px">${t('openOpp')}</p>` : ''}
    ${me.account_type === 'company' ? `<div class="banner" style="margin-top:14px">${t('companyNote')}</div>` : ''}
    <button class="btn" id="edit" style="margin-top:16px">${t('edit')}</button>
    ${me.account_type === 'individual' ? `<h2>${t('skills')}</h2>
      <div class="chips" id="skills">${skills.length ? skills.map(s => `<span class="chip ${s.verification_status === 'verified' ? 'v' : ''}">${s.verification_status === 'verified' ? '✓ ' : ''}${esc(skillName(s.skills))} <small>· ${t(s.level)}</small><button type="button" data-rm="${esc(s.id)}" aria-label="${t('remove')} ${esc(skillName(s.skills))}">×</button></span>`).join('') : `<p class="muted">${t('noSkills')}</p>`}</div>
      <p class="muted" style="font-size:12px;margin-top:8px">${t('selfReported')}</p>
      <form class="card" id="addf"><label class="f">${t('skill')}<select id="sk" required><option value="">…</option></select></label>
        <label class="f">${t('level')}<select id="lv">${['beginner','intermediate','advanced','professional'].map(l => `<option value="${l}">${t(l)}</option>`).join('')}</select></label>
        <button class="btn p" id="addb">${t('add')}</button></form>` : ''}
    <h2>${t('shareLink')}</h2><div class="card" style="margin-top:0"><div dir="ltr" style="font-size:13px;word-break:break-all">${esc(link)}</div><button class="btn" id="copy" style="margin-top:10px">${t('copy')}</button></div>`;
  $('#edit').onclick = vEdit;
  $('#copy').onclick = async () => { try { await navigator.clipboard.writeText(link); toast(t('copied')); } catch { toast(link); } };
  if (me.account_type !== 'individual') return;
  if (!skillCatalog){ const { data, error } = await sb.from('skills').select('id,name_ar,name_en').eq('is_active', true).order('name_en'); if (!error) skillCatalog = data; }
  $('#sk').innerHTML = '<option value="">…</option>' + (skillCatalog || []).slice().sort((a, b) => skillName(a).localeCompare(skillName(b), L)).map(s => `<option value="${s.id}">${esc(skillName(s))}</option>`).join('');
  $('#addf').onsubmit = e => { e.preventDefault(); const sk = $('#sk'); if (!fieldError(sk, sk.value ? '' : t('e_required'))) return;
    busy($('#addb'), async () => { const { error } = await sb.from('user_skills').insert({ user_id: me.id, skill_id: sk.value, level: $('#lv').value }); if (error) return toast(errMsg(error), true); toast(t('saved')); vMe(); }); };
  view.querySelectorAll('[data-rm]').forEach(b => b.onclick = () => busy(b, async () => {
    const { error } = await sb.from('user_skills').update({ archived_at: new Date().toISOString() }).eq('id', b.dataset.rm); // soft archive keeps verification history
    if (error) return toast(errMsg(error), true); vMe(); }));
}

function vEdit(){
  view.innerHTML = `<h1>${t('edit')}</h1><form id="f" novalidate style="margin-top:16px">
    <label class="f">${t('displayName')}<input id="dn" maxlength="80" value="${esc(me.display_name)}"></label>
    <label class="f">${t('username')}<input id="un" dir="ltr" maxlength="30" value="${esc(me.username)}"><span class="hint">${t('usernameHint')}</span></label>
    <label class="f">${t('headline')} <span class="opt"></span><input id="hl" maxlength="120" value="${esc(me.headline)}" dir="auto"></label>
    <label class="f">${t('bio')}<textarea id="bio" rows="4" maxlength="1000" dir="auto">${esc(me.bio)}</textarea></label>
    <label class="check"><input type="checkbox" id="open" ${me.open_to_opportunities ? 'checked' : ''}><span>${t('open')}</span></label>
    <button class="btn p" id="go">${t('save')}</button><button class="btn" type="button" id="cancel">${t('cancel')}</button></form>`;
  $('#cancel').onclick = vMe;
  $('#un').oninput = e => { e.target.value = e.target.value.toLowerCase(); };
  $('#f').onsubmit = e => { e.preventDefault(); const dn = $('#dn'), un = $('#un');
    let ok = fieldError(dn, dn.value.trim() ? '' : t('e_required')); ok = fieldError(un, USERNAME_RE.test(un.value) ? '' : t('e_username')) && ok; if (!ok) return;
    busy($('#go'), async () => {
      const patch = { display_name: dn.value.trim(), username: un.value, headline: $('#hl').value.trim() || null, bio: $('#bio').value.trim() || null, open_to_opportunities: $('#open').checked };
      const { error } = await sb.from('profiles').update(patch).eq('id', me.id);
      if (error) return toast(errMsg(error), true);   // form values stay in place on error
      Object.assign(me, patch); toast(t('saved')); vMe();
    });
  };
}

async function vPublic(username){
  view.innerHTML = '<div class="spinner" role="status"></div>';
  username = String(username || '').toLowerCase();
  if (!USERNAME_RE.test(username)) { view.innerHTML = `<p class="banner">${t('notFound')}</p><a class="btn" href="/app.html" style="margin-top:12px;text-decoration:none">${t('home')}</a>`; return; }
  const { data: p, error } = await sb.from('profiles').select('id,username,display_name,bio,headline,open_to_opportunities,account_type').eq('username', username).maybeSingle();
  if (error) { view.innerHTML = `<div class="banner bad" role="alert">${esc(errMsg(error))}</div>`; return; }
  if (!p) { view.innerHTML = `<p class="banner">${t('notFound')}</p><a class="btn" href="/app.html" style="margin-top:12px;text-decoration:none">${t('home')}</a>`; return; }
  let skills = []; try { skills = await loadSkills(p.id); } catch {}
  view.innerHTML = `<p class="muted" style="margin-bottom:12px">${t('publicProfile')}</p>
    <div class="profile-head"><div class="av" aria-hidden="true">${esc((p.display_name || '?')[0])}</div><div><h1 style="margin:0">${esc(p.display_name)}</h1><div class="muted" dir="ltr" style="text-align:start">@${esc(p.username)}</div></div></div>
    ${p.headline ? `<p dir="auto">${esc(p.headline)}</p>` : ''}${p.bio ? `<p class="muted" style="margin-top:6px" dir="auto">${esc(p.bio)}</p>` : ''}
    ${p.open_to_opportunities ? `<p class="chip v" style="margin-top:10px">${t('openOpp')}</p>` : ''}
    ${skills.length ? `<h2>${t('skills')}</h2><div class="chips">${skills.map(s => `<span class="chip ${s.verification_status === 'verified' ? 'v' : ''}" style="padding:6px 12px">${s.verification_status === 'verified' ? '✓ ' : ''}${esc(skillName(s.skills))} <small>· ${t(s.level)}</small></span>`).join('')}</div><p class="muted" style="font-size:12px;margin-top:8px">${t('selfReported')}</p>` : ''}`;
}

function googleSvg(){ return '<svg width="20" height="20" viewBox="0 0 48 48" aria-hidden="true"><path fill="#FFC107" d="M43.6 20.5H42V20H24v8h11.3C33.7 32.7 29.2 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.4-.4-3.5z"/><path fill="#FF3D00" d="m6.3 14.7 6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/><path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.5 39.6 16.2 44 24 44z"/><path fill="#1976D2" d="M43.6 20.5H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.4-.4-3.5z"/></svg>'; }

// ---------- Router ----------
let recovering = false;
async function route(){
  applyLang();
  if (!configured) return vSetup();
  const u = new URLSearchParams(location.search).get('u');
  if (u) return vPublic(u);
  $('#outBtn').hidden = !session;
  if (recovering) return vNewPassword();
  if (!session) return vLogin();
  try { await loadMe(); } catch (e) { view.innerHTML = `<div class="banner bad" role="alert">${esc(errMsg(e))}</div>`; return; }
  if (!me.age_confirmed_at) return vOnboarding();
  vMe();
}
$('#langBtn').onclick = () => { L = L === 'ar' ? 'en' : 'ar'; localStorage.setItem('wj_lang', L); route(); };
$('#outBtn').onclick = async () => { await sb.auth.signOut(); };
(async () => {
  applyLang();
  if (!configured) return vSetup();
  if (!libLoaded) { view.innerHTML = `<div class="banner bad" role="alert">${esc(t('e_network'))}</div><a class="btn p" href="/app.html" style="text-decoration:none">↻</a>`; return; }
  sb.auth.onAuthStateChange((evt, s) => { session = s; if (evt === 'PASSWORD_RECOVERY') recovering = true; if (evt === 'SIGNED_OUT') { me = null; recovering = false; } if (evt !== 'TOKEN_REFRESHED' && evt !== 'INITIAL_SESSION') route(); });
  const { data } = await sb.auth.getSession(); session = data.session;
  // remove auth callback parameters (code, tokens, errors) from the visible URL after processing
  const q = new URLSearchParams(location.search);
  if (['code','error','error_description','error_code'].some(k => q.has(k)) || /access_token|refresh_token|error=/.test(location.hash)) {
    const keep = q.get('u'); history.replaceState(null, '', '/app.html' + (keep ? '?u=' + encodeURIComponent(keep) : ''));
  }
  route();
})();
