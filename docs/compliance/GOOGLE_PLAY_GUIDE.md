# نشر وهج على Google Play — دليل خطوة بخطوة

> التطبيق = نسخة PWA مغلّفة (Trusted Web Activity) عبر PWABuilder. أي تحديث للموقع يصل للتطبيق مباشرة.
> المطلوب من المالك: حساب مطوّر (25$ مرة واحدة)، تحقق الهوية، و12 مختبرًا لمدة 14 يومًا (للحسابات الشخصية الجديدة).

## 1) حساب المطوّر
1. play.google.com/console → إنشاء حساب (شخصي أو منشأة). المنشأة معفاة من شرط الـ12 مختبر لكنها تحتاج رقم D-U-N-S.
2. ادفع رسوم التسجيل وأكمل التحقق من الهوية.

## 2) توليد ملف التطبيق (مجاني)
1. افتح **pwabuilder.com** والصق: `https://wahaj.platformy.workers.dev/app.html`
2. اضغط **Package for stores → Android → Generate**.
   - Package ID المقترح: `dev.platformy.wahaj` (ثابت للأبد بعد النشر — غيّره قبل أول رفع إن أردت).
   - App name: `وهج | WAHAJ` · Launcher name: `وهج`
   - Theme/Status bar color: `#6B0F2B` · Background: `#FFFFFF`
3. نزّل الملف المضغوط. بداخله: ملف `.aab` للرفع، و**مفتاح التوقيع (signing key) — احفظه في مكان آمن؛ ضياعه يمنع تحديث التطبيق**، وملف `assetlinks.json`.
4. أرسل لي محتوى `assetlinks.json` (ليس فيه أسرار) لأضعه على الموقع في `/.well-known/assetlinks.json` — بدونه يظهر شريط المتصفح أعلى التطبيق.

## 3) إنشاء التطبيق في Play Console
- App name: وهج | WAHAJ · Default language: العربية · App · Free.
- **Policy → App content** (الإجابات الجاهزة):
  - Privacy policy: `https://wahaj.platformy.workers.dev/privacy.html`
  - App access: يتطلب تسجيل دخول → أنشئ حساب مراجعة تجريبي وأعط بياناته هنا.
  - Ads: لا يحتوي إعلانات.
  - Content rating: شبكة اجتماعية، محتوى ينشئه المستخدمون، تواصل بين المستخدمين = نعم، مشاركة الموقع = لا.
  - Target audience: 18+ فقط.
  - Data safety: انظر القسم 5.
  - Account deletion URL: `https://wahaj.platformy.workers.dev/delete-account.html`
  - Child Safety Standards URL: `https://wahaj.platformy.workers.dev/child-safety.html` · جهة الاتصال: بريد الدعم.
- **Store listing**: انظر `STORE_LISTING_AR.md` و`STORE_LISTING_EN.md`. صور الشاشة: من التطبيق الحقيقي (لا صور وهمية).

## 4) الاختبار المغلق (للحساب الشخصي الجديد)
1. Testing → Closed testing → أنشئ track وارفع ملف `.aab`.
2. أضف 12 مختبرًا أو أكثر (قائمة إيميلات) وأرسل لهم رابط الانضمام.
3. يبقون مشتركين 14 يومًا متواصلة. لا ترفع تحديثات كثيرة خلالها.
4. بعدها: **Apply for production** وأجب على الأسئلة بتفاصيل حقيقية.

## 5) Data Safety — الإجابات المطابقة للتطبيق الحالي
| النوع | يُجمع؟ | يُشارك؟ | إلزامي؟ | الغرض |
|---|---|---|---|---|
| الاسم | نعم | لا | نعم | وظائف التطبيق، إدارة الحساب |
| البريد الإلكتروني | نعم | لا | نعم | إدارة الحساب، التواصل |
| معرّفات المستخدم | نعم | لا | نعم | وظائف التطبيق |
| الصور (صورة شخصية، صور الأعمال) | نعم | لا | لا | وظائف التطبيق |
| الرسائل داخل التطبيق | نعم | لا | لا | وظائف التطبيق |
| محتوى ينشئه المستخدم (نبذة، مهارات، أعمال) | نعم | لا | لا | وظائف التطبيق |
| الموقع، جهات الاتصال، الصوت، الملفات، بيانات الجهاز | لا | — | — | — |
- التشفير أثناء النقل: نعم (HTTPS). - طلب الحذف: نعم (داخل التطبيق + صفحة الويب).
- مزودو الخدمة (Supabase، Cloudflare) يعالجون البيانات نيابة عنّا ولا تُعد "مشاركة" حسب تعريف Google.

## 6) قبل الإرسال (حالة اليوم)
- [x] حذف الحساب داخل التطبيق + صفحة ويب
- [x] الإبلاغ والحظر
- [x] لوحة إشراف (يجب تعيين مشرف فعلي — انظر أدناه)
- [x] صفحات: الخصوصية، الشروط، إرشادات المجتمع، سلامة الأطفال، الدعم (مسودات — تحتاج مراجعة قانونية)
- [ ] اسم الجهة المشغّلة في الصفحات القانونية
- [ ] بريد دعم رسمي (حاليًا yaassmin38@gmail.com)
- [ ] assetlinks.json بعد توليد التطبيق
- [ ] 12 مختبرًا × 14 يومًا

### تعيين نفسك مشرفًا (مرة واحدة، Supabase → SQL Editor)
```sql
insert into admin_members (user_id, role_id)
select u.id, r.id from auth.users u, admin_roles r
where u.email = 'YOUR-EMAIL@example.com' and r.name = 'super_admin'
on conflict do nothing;
```

## Apple App Store
Apple غالبًا ترفض التطبيقات التي تغلّف موقعًا (Guideline 4.2). يحتاج تطبيق Expo/React Native حقيقيًا + جهاز Mac + حساب Apple Developer (99$/سنة). غير ممكن من بيئة البناء الحالية.
