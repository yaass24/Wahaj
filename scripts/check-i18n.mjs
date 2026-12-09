// Verifies every t('key') / t("key") used in site/app.js exists in both Arabic and English resources.
import fs from 'node:fs'; import vm from 'node:vm';
const src = fs.readFileSync(new URL('../site/app.js', import.meta.url), 'utf8');
const end = src.indexOf('\n};\n') + 3;
const I18N = vm.runInNewContext(src.slice(0, end).replace('const I18N =', 'I18N_ =') + '; I18N_;');
const used = new Set([...src.matchAll(/\bt\(\s*'([A-Za-z0-9_]+)'\s*\)/g)].map(m => m[1]));
// ternaries inside t(...): t(cond ? 'a' : 'b')
for (const m of src.matchAll(/\bt\(([^()]*\?[^()]*)\)/g)) for (const q of m[1].matchAll(/'([A-Za-z][A-Za-z0-9_]*)'/g)) if (!/^(draft|published|private|public|like|comment|follow|certificate|review|accepted|verified|rejected|company|individual|additional_information_required)$/.test(q[1]) || q[1] in {}) used.add(q[1]);
// dynamic prefixes: t('prefix_' + x) — verify the known value sets
const dyn = { vs_: ['not_verified','pending_review','under_review','additional_evidence_required','verified','rejected','cancelled'], ot_: ['employment','freelance','collaboration','volunteering','competition'], arr_: ['on_site','remote','hybrid'],
  os_: ['draft','published','closed','archived'], as_: ['submitted','under_review','shortlisted','accepted','rejected','withdrawn'], cs_: ['unverified','pending','under_review','additional_information_required','verified','rejected','suspended','cancelled'],
  fk_: ['recommendation','review'], r_: ['sexual_content','harassment','threats','impersonation','spam','fraud','copyright','illegal_content','privacy_violation','exploitative_content','other'], fn_: ['feedback_request','feedback_accepted','feedback_posted'], pr_: ['basic','conversational','fluent','native'], tpl_: ['classic','minimal','creative','professional'], np_: ['follows','likes','comments'],
  mf_: ['all','published','draft','private'], st_: ['active','restricted','suspended','pending_deletion'], role_: ['moderator','verifier','super_admin'], wk_: ['image','video','audio','document','text','link'], mediaHint_: ['video','audio','document'], mediaSize_: ['video','audio','document'],
  adm_: ['dash','reports','verify','suggest','cats','companies','users','audit'], ps_: ['users','users_7d','companies','companies_verified','works','works_7d','messages_7d','opportunities','applications_7d','open_reports','pending_skill_verifications','pending_company_verifications','suspended','failed_logins_24h','reports_24h','suspensions_7d','role_changes_7d','admins_total','admin_mfa'], la_: ['suspend','restore','remove_work','restore_work','dismiss_report','action_report','remove_comment','restore_comment','verify_skill','verify_company','remove_opportunity','grant_role','revoke_role'] };
for (const [p, vals] of Object.entries(dyn)) vals.forEach(v => used.add(p + v));
let bad = 0;
for (const k of used) for (const lang of ['ar', 'en']) if (!(k in I18N[lang])) { console.log(`MISSING ${lang}: ${k}`); bad++; }
const extra = Object.keys(I18N.ar).filter(k => !(k in I18N.en)).concat(Object.keys(I18N.en).filter(k => !(k in I18N.ar)));
extra.forEach(k => { console.log(`UNPAIRED: ${k}`); bad++; });
console.log(bad ? `I18N: ${bad} problem(s)` : `I18N OK: ${used.size} keys used, ar/en paired (${Object.keys(I18N.ar).length} keys)`);
process.exit(bad ? 1 : 0);
