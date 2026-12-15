// WAHAJ demo mode (owner 2026-12-13): a "try the demo" button opens the app with sample data that lives only in this
// browser tab. It replaces the Supabase client before app.js loads. Nothing is sent to the real database; every
// write stays in memory and disappears when the tab closes. A banner makes the demo state obvious and offers an exit.
(function () {
  const qs = new URLSearchParams(location.search);
  try {
    if (qs.get('demo') === '1') sessionStorage.setItem('wj_demo', qs.get('as') === 'company' ? 'company' : 'user');
    if (qs.get('demo') === '0') sessionStorage.removeItem('wj_demo');
  } catch {}
  let mode = null; try { mode = sessionStorage.getItem('wj_demo'); } catch {}
  if (!mode) return;

  // ---------- sample data ----------
  const id = n => 'd0000000-0000-4000-8000-' + String(n).padStart(12, '0');
  const ago = d => new Date(Date.now() - d * 864e5).toISOString();
  const ME = mode === 'company' ? id(102) : id(1);
  const CAT = [['photo', 'تصوير', 'Photography'], ['callig', 'خط عربي', 'Calligraphy'], ['design', 'تصميم', 'Design'], ['code', 'برمجة', 'Programming'], ['music', 'موسيقى', 'Music'], ['draw', 'رسم', 'Drawing'], ['write', 'كتابة', 'Writing'], ['other', 'أخرى', 'Other']]
    .map((c, i) => ({ id: id(200 + i), slug: c[0], name_ar: c[1], name_en: c[2], parent_id: null, is_active: true, position: i }));
  const SK = [['تصوير بورتريه', 'Portrait photography', 0], ['خط الثلث', 'Thuluth', 1], ['هوية بصرية', 'Brand identity', 2], ['تطوير واجهات', 'Front-end development', 3], ['عزف عود', 'Oud', 4], ['رسم رقمي', 'Digital painting', 5], ['كتابة قصصية', 'Storytelling', 6], ['تصوير معماري', 'Architectural photography', 0]]
    .map((s, i) => ({ id: id(300 + i), name_ar: s[0], name_en: s[1], category_id: CAT[s[2]].id, is_active: true }));
  const P = [['reem', 'ريم العتيبي', 'مصورة بورتريه · الرياض', 0], ['fahad', 'فهد الدوسري', 'خطاط ومصمم حروف', 1], ['noura', 'نورة القحطاني', 'مصممة هويات بصرية', 2], ['omar', 'عمر الشمري', 'مطور واجهات', 3], ['sara', 'سارة المطيري', 'رسامة رقمية', 5], ['khalid', 'خالد الحربي', 'عازف عود ومؤلف', 4], ['lama', 'لمى الزهراني', 'كاتبة قصص قصيرة', 6], ['yousef', 'يوسف البلوشي', 'مصور معماري · مسقط', 0]]
    .map((p, i) => ({ id: id(1 + i), username: p[0], display_name: p[1], headline: p[2], bio: null, avatar_key: null, open_to_opportunities: i % 2 === 0, account_type: 'individual', status: 'active', created_at: ago(60 - i * 5), talent_category_id: CAT[p[3]].id, cover_key: null, profile_template: 'classic', profile_design: null }));
  P[0].bio = 'أصوّر الناس في ضوء الرياض الطبيعي منذ ٢٠١٨. أبحث عن اللحظة الصادقة قبل أن ينتبه صاحبها للكاميرا.';
  const CO = [['studio_noor', 'استوديو نور', 'وكالة إبداعية'], ['tech_dune', 'تقنية الكثبان', 'شركة برمجيات'], ['oud_house', 'بيت العود', 'مؤسسة موسيقية']]
    .map((c, i) => ({ id: id(101 + i), username: c[0], display_name: c[1], headline: c[2], bio: null, avatar_key: null, open_to_opportunities: false, account_type: 'company', status: 'active', created_at: ago(90), talent_category_id: null }));
  const profiles = P.concat(CO);
  const art = (seed, w, h, title) => { // abstract artwork as an inline SVG image (allowed by CSP img-src data:)
    const pal = [['#2F4858', '#86BBD8', '#F6AE2D'], ['#EDE7E3', '#82C0CC', '#16697A'], ['#3D405B', '#E07A5F', '#F4F1DE'], ['#264653', '#2A9D8F', '#E9C46A'], ['#F1FAEE', '#A8DADC', '#457B9D'], ['#0D1B2A', '#778DA9', '#E0E1DD'], ['#606C38', '#FEFAE0', '#DDA15E'], ['#FFCDB2', '#B5838D', '#6D6875']][seed % 8];
    const r = n => ((seed * 9301 + n * 49297) % 233280) / 233280;
    let s = `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 ${w} ${h}'><rect width='${w}' height='${h}' fill='${pal[0]}'/>`;
    for (let i = 0; i < 6; i++) s += `<circle cx='${(r(i) * w) | 0}' cy='${(r(i + 9) * h) | 0}' r='${(40 + r(i + 3) * w / 3) | 0}' fill='${pal[1 + (i % 2)]}' opacity='${(0.35 + r(i + 5) * 0.5).toFixed(2)}'/>`;
    s += `<path d='M0 ${h * 0.8} Q${w / 2} ${h * (0.5 + r(7) * 0.3)} ${w} ${h * 0.75}' stroke='${pal[1]}' stroke-width='${w / 40}' fill='none' stroke-linecap='round'/></svg>`;
    return 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(s);
  };
  const TITLES = ['ضوء الصباح', 'حروف من ذهب', 'هوية مقهى بُن', 'واجهة تطبيق رحلات', 'لحن البحر', 'مدينة الغروب', 'حكاية قصيرة: الباب الأزرق', 'تفاصيل العمارة النجدية', 'بورتريه الجدة', 'لوحة الثلث', 'شعار معرض الكتاب', 'لوحة تحكم بيانات', 'تقاسيم مقام بياتي', 'شخصيات خيالية', 'مقال: الكتابة كل يوم', 'قصر المصمك ليلًا'];
  const works = TITLES.map((t, i) => { const o = P[i % 8]; const w = [1200, 900, 1600][i % 3], h = [1500, 900, 1000][i % 3]; const kind = i % 8 === 6 || i === 14 ? 'text' : 'image';
    return { id: id(400 + i), owner_id: o.id, title: t, description: kind === 'text' ? 'نص تجريبي يوضح كيف تظهر الأعمال المكتوبة في وهج، مع فقرة قصيرة عن الفكرة وطريقة التنفيذ.' : 'عمل تجريبي لعرض شكل الصفحة.', kind, visibility: 'public', status: 'published', moderation: i === 11 ? 'removed' : 'active', category_id: o.talent_category_id, image_path: kind === 'image' ? `demo/${i}.svg` : null, thumb_path: null, image_w: kind === 'image' ? w : null, image_h: kind === 'image' ? h : null, image_color: null, media_path: null, link_url: null, created_at: ago(i * 2 + 1), __art: art(i + 1, w, h) }; });
  const user_skills = P.map((p, i) => ({ user_id: p.id, skill_id: SK[i].id, level: ['beginner', 'intermediate', 'advanced', 'expert'][i % 4], description: null, position: 0, archived_at: null, verification_status: i % 3 === 0 ? 'verified' : 'none', skills: null }));
  const work_skills = works.map((w, i) => ({ work_id: w.id, skill_id: SK[i % 8].id }));
  const opportunities = [['مصور لحملة رمضان', 'freelance', 0], ['مطور واجهات React', 'employment', 1], ['عازف عود لحفل', 'collaboration', 2], ['مصمم هوية لمطعم', 'freelance', 0]]
    .map((o, i) => ({ id: id(500 + i), company_id: CO[o[2]].id, title: o[0], description: 'فرصة تجريبية لعرض شكل الفرص في وهج. التفاصيل الكاملة تظهر هنا مع المتطلبات وطريقة التقديم.', type: o[1], arrangement: 'hybrid', location: 'الرياض', deadline: new Date(Date.now() + (10 + i * 5) * 864e5).toISOString().slice(0, 10), status: i === 3 ? 'draft' : 'published', moderation: 'active', created_at: ago(i + 2), updated_at: ago(i + 2) }));
  const applications = [[0, 0, 'submitted'], [1, 3, 'under_review'], [2, 5, 'shortlisted'], [0, 7, 'submitted']].map((a, i) => ({ id: id(600 + i), opportunity_id: opportunities[a[0]].id, applicant_id: P[a[1]].id, cover_note: 'مهتم بالفرصة وأرفقت أعمالي.', work_id: null, status: a[2], created_at: ago(i + 1), updated_at: ago(i + 1) }));
  const company_profiles = CO.map((c, i) => ({ profile_id: c.id, legal_name: c.display_name, industry: ['وكالة إبداعية', 'تقنية', 'موسيقى'][i], website: 'https://example.com', city: 'الرياض', description: 'جهة تجريبية لعرض شكل صفحات الشركات في وهج.', verification_status: i === 2 ? 'pending' : 'verified', verified_at: i === 2 ? null : ago(20), updated_at: ago(5) }));
  const reports = [[2, 'spam'], [11, 'inappropriate'], [5, 'copyright']].map((r, i) => ({ id: id(700 + i), reporter_id: P[(i + 3) % 8].id, work_id: works[r[0]].id, profile_id: null, reason: r[1], details: 'بلاغ تجريبي', status: 'open', created_at: ago(i), handled_by: null }));
  const db = {
    profiles, categories: CAT, skills: SK, works, user_skills, work_skills, opportunities, applications, company_profiles, reports,
    work_likes: works.slice(0, 10).map((w, i) => ({ work_id: w.id, user_id: P[(i + 1) % 8].id, created_at: ago(i) })),
    work_comments: works.slice(0, 6).map((w, i) => ({ id: id(800 + i), work_id: w.id, author_id: P[(i + 2) % 8].id, body: ['شغل جميل جدًا', 'الألوان رهيبة', 'كيف سويت الإضاءة؟', 'ماشاء الله', 'أبدعت', 'ننتظر الجديد'][i], moderation: 'active', created_at: ago(i) })),
    user_follows: P.slice(1, 6).map(p => ({ follower_id: p.id, followee_id: P[0].id, created_at: ago(3) })).concat(P.slice(2, 5).map(p => ({ follower_id: P[0].id, followee_id: p.id, created_at: ago(2) }))),
    bookmarks: [], boards: [], board_items: [], work_reposts: [], blocks: [], category_follows: [], user_interests: [], saved_candidates: [],
    profile_links: [], profile_locations: [], profile_languages: [], profile_achievements: [], profile_settings: [], languages: [],
    skill_suggestions: [{ id: id(900), user_id: P[4].id, name_ar: 'تصميم ثلاثي الأبعاد', name_en: '3D design', category_id: CAT[2].id, status: 'pending', created_at: ago(1) }],
    skill_verification_requests: [{ id: id(910), user_id: P[2].id, user_skill_id: null, skill_id: SK[2].id, status: 'pending', note: 'روابط أعمال منشورة', created_at: ago(2) }],
    company_verification_requests: [{ id: id(920), company_id: CO[2].id, status: 'pending', created_at: ago(1) }],
    feedback_requests: [], feedback: [], messages: [], conversations: [],
    platform_settings: [{ key: 'announcement', value: { on: false, ar: '', en: '' } }, { key: 'maintenance', value: { on: false } }, { key: 'features', value: { signups: true, messaging: true, opportunities: true, uploads: true } }],
  };
  const conv = [[1, ['هلا ريم! شفت شغلك في وهج وعجبني', 'شكرًا فهد', 'نبي نتعاون في مشروع خط وتصوير؟']], [3, ['مرحبا، عندنا فرصة تناسبك', 'أكيد، أرسل التفاصيل']]];
  const convos = conv.map((c, i) => ({ id: id(950 + i), other: P[c[0]], msgs: c[1] }));
  convos.forEach(c => c.msgs.forEach((b, j) => db.messages.push({ id: id(960 + db.messages.length), conversation_id: c.id, sender_id: j % 2 ? ME : c.other.id, body: b, client_id: id(990 + db.messages.length), created_at: ago(1 - j * 0.01) })));
  const notifs = [['follow', 1], ['like', 2], ['comment', 3], ['follow', 4]].map((n, i) => ({ id: id(1000 + i), kind: n[0], created_at: ago(i * 0.3), read_at: null, actor_id: P[n[1]].id, actor_username: P[n[1]].username, actor_display_name: P[n[1]].display_name, actor_avatar_key: null, i_follow_back: false, work_id: n[0] === 'follow' ? null : works[0].id, work_title: n[0] === 'follow' ? null : works[0].title }));
  const audit = [['remove_work', 'محتوى مخالف'], ['verify_skill', 'توثيق مهارة'], ['suspend', 'سبام متكرر']].map((a, i) => ({ id: id(1100 + i), action: a[0], created_at: ago(i + 1), reason: a[1], actor_username: 'reem', target_username: P[i + 2].username, target_work: null }));

  // ---------- tiny query engine ----------
  const sing = t => t.replace(/ies$/, 'y').replace(/s$/, '');
  const splitTop = s => { const out = []; let d = 0, cur = ''; for (const ch of s) { if (ch === '(') d++; if (ch === ')') d--; if (ch === ',' && !d) { out.push(cur.trim()); cur = ''; } else cur += ch; } if (cur.trim()) out.push(cur.trim()); return out; };
  function parseSel(sel) { return splitTop(sel || '*').map(x => { const m = x.match(/^(?:(\w+):)?(\w+)(?:!(\w+))?\((.*)\)$/s); return m ? { alias: m[1] || m[2], table: m[2], hint: m[3] || '', inner: parseSel(m[4]) } : { col: x }; }); }
  function embed(row, table, e) {
    const tgt = db[e.table] || []; let fk = null;
    if (e.hint && e.hint !== 'inner') { const h = e.hint.replace(/_fkey$/, ''); fk = Object.keys(row).filter(k => h.endsWith('_' + k) || h === k).sort((a, b) => b.length - a.length)[0] || null; }
    if (!fk) { const back = sing(table) + '_id'; if (tgt.length && back in tgt[0] && !(sing(e.table) + '_id' in row)) return tgt.filter(r => r[back] === row.id).map(r => shape(r, e.table, e.inner)); }
    fk = fk || [sing(e.table) + '_id', 'owner_id', 'user_id', 'company_id', 'author_id', 'actor_id', 'applicant_id', 'sender_id'].find(k => k in row);
    const hit = fk ? tgt.find(r => r.id === row[fk] || (e.table === 'company_profiles' && r.profile_id === row[fk])) : null;
    return hit ? shape(hit, e.table, e.inner) : null;
  }
  function shape(row, table, sel) { const o = { ...row }; sel.forEach(e => { if (e.table) o[e.alias] = embed(row, table, e); }); if (table === 'user_skills' && !o.skills) o.skills = SK.find(s => s.id === row.skill_id) || null; return o; }
  const get = (o, path) => path.split('.').reduce((a, k) => (a == null ? a : a[k]), o);
  function q(table) {
    const st = { f: [], ord: null, from: 0, to: null, lim: null, sel: parseSel('*'), op: 'select', payload: null, count: false, head: false };
    const api = {
      select(s, o) { if (st.op === 'select') st.sel = parseSel(s); else st.ret = true; if (o && o.count) st.count = true; if (o && o.head) st.head = true; return api; },
      eq(c, v) { st.f.push(r => get(r, c) === v); return api; }, neq(c, v) { st.f.push(r => get(r, c) !== v); return api; },
      in(c, vs) { st.f.push(r => (vs || []).includes(get(r, c))); return api; }, is(c, v) { st.f.push(r => (get(r, c) ?? null) === v); return api; },
      gt(c, v) { st.f.push(r => get(r, c) > v); return api; }, gte(c, v) { st.f.push(r => get(r, c) >= v); return api; }, lt(c, v) { st.f.push(r => get(r, c) < v); return api; }, lte(c, v) { st.f.push(r => get(r, c) <= v); return api; },
      ilike(c, v) { const re = new RegExp('^' + String(v).replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/%/g, '.*') + '$', 'i'); st.f.push(r => re.test(String(get(r, c) ?? ''))); return api; },
      like(c, v) { return api.ilike(c, v); }, or() { return api; }, not() { return api; }, contains() { return api; }, match(o) { Object.entries(o).forEach(([k, v]) => api.eq(k, v)); return api; }, filter() { return api; }, textSearch() { return api; },
      order(c, o) { (st.ord = st.ord || []).push([c, !(o && o.ascending === false) ? 1 : -1]); return api; }, range(a, b) { st.from = a; st.to = b; return api; }, limit(n) { st.lim = n; return api; },
      insert(p) { st.op = 'insert'; st.payload = p; return api; }, upsert(p) { st.op = 'upsert'; st.payload = p; return api; }, update(p) { st.op = 'update'; st.payload = p; return api; }, delete() { st.op = 'delete'; return api; },
      single() { st.one = 'single'; return api; }, maybeSingle() { st.one = 'maybe'; return api; },
      then(res, rej) { return Promise.resolve().then(run).then(res, rej); },
    };
    function rows() {
      const base = db[table] || (db[table] = []);
      const embedsInner = st.sel.filter(e => e.table && e.hint === 'inner');
      let out = base.map(r => shape(r, table, st.sel));
      out = out.filter(r => embedsInner.every(e => r[e.alias]) && st.f.every(f => { try { return f(r); } catch { return false; } }));
      return out;
    }
    function run() {
      const base = db[table] || (db[table] = []);
      if (st.op === 'insert' || st.op === 'upsert') { const list = (Array.isArray(st.payload) ? st.payload : [st.payload]).map(p => ({ id: p.id || crypto.randomUUID(), created_at: new Date().toISOString(), ...p })); base.unshift(...list); const d = Array.isArray(st.payload) ? list : list[0]; return { data: st.ret || st.one ? d : null, error: null }; }
      if (st.op === 'update') { const hit = rows(); hit.forEach(h => { const r = base.find(x => (x.id && x.id === h.id) || x === h); if (r) Object.assign(r, st.payload); }); return { data: st.one ? hit[0] || null : null, error: null }; }
      if (st.op === 'delete') { const hit = new Set(rows().map(r => r.id)); db[table] = base.filter(r => !hit.has(r.id)); return { data: null, error: null }; }
      let out = rows(); if (st.ord) out.sort((a, b) => { for (const [c, d] of st.ord) { if (a[c] > b[c]) return d; if (a[c] < b[c]) return -d; } return 0; });
      const n = out.length; if (st.to !== null) out = out.slice(st.from, st.to + 1); if (st.lim) out = out.slice(0, st.lim);
      if (st.head) return { data: null, count: n, error: null };
      if (st.one) return { data: out[0] || null, error: st.one === 'single' && !out[0] ? { code: 'PGRST116', message: 'not found' } : null, count: st.count ? n : null };
      return { data: out, error: null, count: st.count ? n : null };
    }
    return api;
  }

  // ---------- RPCs ----------
  const byId = i => profiles.find(p => p.id === i) || {};
  const norm = s => String(s || '').toLowerCase().replace(/^@/, '');
  const live = w => w.moderation === 'active';
  const RPC = {
    has_admin_permission: () => mode === 'user', admin_membership_pending_mfa: () => false, get_my_account: () => [{ status: 'active', age_confirmed_at: ago(30), onboarding_completed_at: ago(30), preferred_locale: 'ar' }],
    unread_notification_count: () => notifs.filter(n => !n.read_at).length, unread_message_count: () => 1, mark_notifications_read: () => { notifs.forEach(n => { n.read_at = new Date().toISOString(); }); return null; }, mark_conversation_read: () => null,
    my_notifications: () => notifs, my_blocked_users: () => [], accept_terms: () => null, confirm_age_and_account_type: () => null,
    my_conversations: () => convos.map(c => { const m = db.messages.filter(x => x.conversation_id === c.id); const last = m[m.length - 1] || {}; return { conversation_id: c.id, other_id: c.other.id, other_username: c.other.username, other_display_name: c.other.display_name, other_avatar_key: null, last_body: last.body, last_at: last.created_at, last_from_me: last.sender_id === ME, unread: c === convos[0] ? 1 : 0, blocked: false }; }),
    start_conversation: a => (convos.find(c => c.other.id === (a.other || a.target || a.other_id)) || convos[0]).id,
    work_stats: a => { const w = a.work || a.work_id || a.p_work; return [{ likes: db.work_likes.filter(x => x.work_id === w).length, comments: db.work_comments.filter(x => x.work_id === w).length, liked: db.work_likes.some(x => x.work_id === w && x.user_id === ME), saved: db.bookmarks.some(x => x.work_id === w && x.user_id === ME), reposts: 0, reposted: false }]; },
    work_comments_list: a => db.work_comments.filter(c => c.work_id === (a.work || a.work_id || a.p_work)).map(c => { const p = byId(c.author_id); return { id: c.id, body: c.body, created_at: c.created_at, author_id: c.author_id, author_username: p.username, author_display_name: p.display_name, author_avatar_key: null, can_delete: c.author_id === ME }; }),
    profile_stats: a => { const t = a.target || a.profile || a.p_id || a.uid; return [{ followers: db.user_follows.filter(f => f.followee_id === t).length, following: db.user_follows.filter(f => f.follower_id === t).length, works: works.filter(w => w.owner_id === t && live(w)).length, is_following: db.user_follows.some(f => f.follower_id === ME && f.followee_id === t), follows_me: db.user_follows.some(f => f.followee_id === ME && f.follower_id === t), can_message: true }]; },
    profile_feedback: () => [{ id: id(1200), kind: 'recommendation', body: 'تعاملت معها في مشروع تصوير، ملتزمة بالمواعيد وشغلها احترافي جدًا.', rating: null, created_at: ago(5), author_username: 'fahad', author_display_name: 'فهد الدوسري', author_avatar_key: null, hidden: false }],
    search_people: a => profiles.filter(p => (!a.category || p.talent_category_id === a.category) && (a.category && !norm(a.q) || (norm(a.q) && (p.username.includes(norm(a.q)) || p.display_name.includes(a.q))))),
    search_works: a => works.filter(w => live(w) && norm(a.q) && w.title.includes(a.q)),
    search_talent: a => user_skills.filter(us => !a.skill || us.skill_id === a.skill).map(us => { const p = byId(us.user_id); const s = SK.find(x => x.id === us.skill_id); return { id: p.id, username: p.username, display_name: p.display_name, headline: p.headline, avatar_key: null, skill_name_ar: s.name_ar, skill_name_en: s.name_en, level: us.level, verified: us.verification_status === 'verified' }; }).filter(r => !a.verified_only || r.verified),
    admin_platform_stats: () => ({ users: P.length, users_7d: 3, companies: CO.length, companies_verified: 2, works: works.length, works_7d: 6, messages_7d: db.messages.length, opportunities: opportunities.length, applications_7d: applications.length, open_reports: reports.filter(r => r.status === 'open').length, pending_skill_verifications: 1, pending_company_verifications: 1, suspended: 0 }),
    admin_security_events: () => ({ failed_logins_24h: 4, reports_24h: 2, suspensions_7d: 1, role_changes_7d: 0, admins_total: 2, admin_mfa_required: true }),
    admin_timeseries: a => Array.from({ length: a.days || 30 }, (_, i) => { const d = new Date(Date.now() - ((a.days || 30) - 1 - i) * 864e5).toISOString().slice(0, 10); const s = Math.sin(i / 3) + 1; return { day: d, signups: Math.round(2 + s * 3 + i / 6), works: Math.round(3 + s * 4 + i / 5), reports: Math.round(s), applications: Math.round(1 + s * 2) }; }),
    admin_list_works: a => works.filter(w => (a.state === 'removed' ? !live(w) : a.state === 'active' ? live(w) : a.state === 'reported' ? reports.some(r => r.work_id === w.id && r.status === 'open') : true) && (!a.q || w.title.includes(a.q) || byId(w.owner_id).username.includes(norm(a.q)))).map(w => ({ id: w.id, title: w.title, kind: w.kind, status: w.status, visibility: w.visibility, moderation: w.moderation, created_at: w.created_at, owner_id: w.owner_id, owner_username: byId(w.owner_id).username, owner_name: byId(w.owner_id).display_name, open_reports: reports.filter(r => r.work_id === w.id && r.status === 'open').length, thumb_path: null, image_path: w.image_path })),
    admin_list_opportunities: a => opportunities.filter(o => (a.state === 'all' || (a.state === 'removed' ? o.moderation === 'removed' : o.moderation === 'active' && o.status === a.state)) && (!a.q || o.title.includes(a.q))).map(o => ({ id: o.id, title: o.title, type: o.type, status: o.status, moderation: o.moderation, deadline: o.deadline, created_at: o.created_at, company_id: o.company_id, company_username: byId(o.company_id).username, company_name: byId(o.company_id).display_name, applications: applications.filter(x => x.opportunity_id === o.id).length, pending: applications.filter(x => x.opportunity_id === o.id && ['submitted', 'under_review'].includes(x.status)).length })),
    admin_moderate: a => { if (a.target_work) { const w = works.find(x => x.id === a.target_work); if (w) w.moderation = a.action === 'remove_work' ? 'removed' : 'active'; } if (a.report) { const r = reports.find(x => x.id === a.report); if (r) r.status = a.action === 'dismiss_report' ? 'dismissed' : 'actioned'; } if (a.target_profile) { const p = byId(a.target_profile); p.status = a.action === 'suspend' ? 'suspended' : 'active'; } return null; },
    admin_remove_opportunity: a => { const o = opportunities.find(x => x.id === a.opp); if (o) o.moderation = 'removed'; return null; }, admin_restore_opportunity: a => { const o = opportunities.find(x => x.id === a.opp); if (o) o.moderation = 'active'; return null; },
    admin_set_setting: a => { const s = db.platform_settings.find(x => x.key === a.setting); if (s) s.value = a.val; return null; },
    admin_search_users: a => profiles.filter(p => !a.q || p.username.includes(norm(a.q)) || p.display_name.includes(a.q)).map(p => ({ id: p.id, username: p.username, display_name: p.display_name, account_type: p.account_type, status: p.status, created_at: p.created_at, open_reports: 0, roles: p.id === ME ? 'super_admin' : '' })),
    admin_audit_log: () => audit, admin_decide_verification: () => null, admin_decide_suggestion: () => null, admin_decide_company: () => null, admin_set_role: () => null, delete_my_account: () => { throw new Error('demo'); },
  };

  // ---------- client ----------
  let cb = null; const session = { user: { id: ME, email: 'demo@wahaj.local' }, access_token: 'demo', expires_at: Math.floor(Date.now() / 1000) + 86400 };
  const client = {
    from: q,
    rpc(name, args) { return Promise.resolve().then(() => { const f = RPC[name]; if (!f) return { data: null, error: null }; try { return { data: f(args || {}), error: null }; } catch (e) { return { data: null, error: { message: 'demo mode: ' + name } }; } }); },
    storage: { from() { return {
      createSignedUrls(ps) { return Promise.resolve({ data: ps.map(p => { const w = works.find(x => x.image_path === p || x.thumb_path === p); return { path: p, signedUrl: w ? w.__art : art(7, 800, 800) }; }), error: null }); },
      createSignedUrl(p) { return this.createSignedUrls([p]).then(r => ({ data: { signedUrl: r.data[0].signedUrl }, error: null })); },
      upload() { return Promise.resolve({ data: {}, error: null }); }, remove() { return Promise.resolve({ data: [], error: null }); },
      getPublicUrl() { return { data: { publicUrl: art(3, 200, 200) } }; } }; } },
    auth: {
      getSession: () => Promise.resolve({ data: { session }, error: null }), getUser: () => Promise.resolve({ data: { user: session.user }, error: null }),
      onAuthStateChange(f) { cb = f; setTimeout(() => f('INITIAL_SESSION', session)); return { data: { subscription: { unsubscribe() {} } } }; },
      signOut() { exitDemo(); return Promise.resolve({ error: null }); },
      signInWithPassword: () => Promise.resolve({ error: null }), signUp: () => Promise.resolve({ error: null }), signInWithOAuth: () => Promise.resolve({ error: null }), signInWithIdToken: () => Promise.resolve({ error: null }),
      resetPasswordForEmail: () => Promise.resolve({ error: null }), updateUser: () => Promise.resolve({ data: {}, error: null }), setSession: () => Promise.resolve({ error: null }), refreshSession: () => Promise.resolve({ data: { session }, error: null }),
      mfa: { getAuthenticatorAssuranceLevel: () => Promise.resolve({ data: { currentLevel: 'aal2', nextLevel: 'aal2' } }), listFactors: () => Promise.resolve({ data: { totp: [], all: [] } }), enroll: () => Promise.resolve({ error: { message: 'demo mode' } }), challenge: () => Promise.resolve({ error: { message: 'demo mode' } }), verify: () => Promise.resolve({ error: { message: 'demo mode' } }), unenroll: () => Promise.resolve({ error: null }) },
    },
    channel() { const ch = { on() { return ch; }, subscribe() { return ch; }, unsubscribe() { return Promise.resolve(); }, send() { return Promise.resolve(); } }; return ch; },
    removeChannel() { return Promise.resolve(); }, removeAllChannels() { return Promise.resolve(); },
    functions: { invoke: () => Promise.resolve({ data: null, error: { message: 'demo mode' } }) },
  };
  function exitDemo() { try { sessionStorage.removeItem('wj_demo'); } catch {} location.replace('/app.html?demo=0'); }
  window.WAHAJ_DEMO = { mode, exit: exitDemo };
  window.WAHAJ_CONFIG = Object.assign({}, window.WAHAJ_CONFIG || {}, { supabaseUrl: 'https://demo.invalid', supabaseAnonKey: 'demo', maintenance: false });
  window.supabase = { createClient: () => client };

  // banner
  const show = () => {
    if (document.getElementById('demob')) return;
    const ar = (localStorage.getItem('wj_lang') || 'ar') !== 'en';
    const b = document.createElement('div'); b.id = 'demob'; b.className = 'demob'; b.setAttribute('role', 'status');
    b.innerHTML = `<span>${ar ? 'وضع تجريبي: بيانات وهمية داخل متصفحك فقط، وما ينحفظ شي' : 'Demo mode: sample data in your browser only. Nothing is saved.'}</span><button type="button" id="demox">${ar ? 'خروج من التجربة' : 'Exit demo'}</button>`;
    document.body.prepend(b); document.getElementById('demox').onclick = exitDemo;
  };
  if (document.body) show(); else document.addEventListener('DOMContentLoaded', show);
})();
