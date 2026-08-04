# قائمة يوم الإطلاق — سبوره 1.0.5+6

نفّذ **بالترتيب**. الحالة بعد فحص آلي بتاريخ 2026-08-04.

---

## المرحلة 0 — حرج: روابط الخصوصية/الشروط العامة

| # | الخطوة | الحالة |
|---|--------|--------|
| 0.0 | روابط قانونية عامة تعمل | ❌ **404 الآن** |

بعد جعل المستودع **Private** توقفت الروابط العامة:

| الرابط | النتيجة |
|--------|---------|
| jsDelivr privacy/terms | HTTP 404 |
| GitHub Pages privacy/terms | HTTP 404 |

**Play وApp Store يرفضان بدون رابط HTTPS عام.**

### أصلح الآن (اختر واحداً)

**أ) تفعيل GitHub Pages**  
1. https://github.com/farstyby85-crypto/Saporh_1/settings/pages  
2. Source → **GitHub Actions** → Save  
3. Actions → **Deploy legal pages** → Run workflow  
4. تحقق: `https://farstyby85-crypto.github.io/Saporh_1/privacy/`  

(قد يلزم GitHub Pro لصفحات مستودع خاص)

**ب) مستودع عام للقانونيات فقط**  
انسخ `privacy/` و `terms/` إلى مستودع عام، ثم ابنِ بـ:

```bash
--dart-define=PRIVACY_POLICY_URL=https://USER.github.io/LEGAL_REPO/privacy/ \
--dart-define=TERMS_URL=https://USER.github.io/LEGAL_REPO/terms/
```

**ج) Netlify/Vercel** — ارفع المجلدين واحصل على رابط عام.

> شاشات الخصوصية داخل التطبيق لا تكفي لصفحة المتجر.

---

## المرحلة 0ب — دمج PRs المفتوحة

| # | PR | الغرض | من؟ |
|---|-----|--------|-----|
| 0.1 | [#24](https://github.com/farstyby85-crypto/Saporh_1/pull/24) | مفتاح Android | ⬜ دمج |
| 0.2 | [#23](https://github.com/farstyby85-crypto/Saporh_1/pull/23) | سكربت IPA | ⬜ دمج |
| 0.3 | [#25](https://github.com/farstyby85-crypto/Saporh_1/pull/25) | مجلد توقيع iOS | ⬜ دمج |

```bash
git checkout main && git pull origin main
```

---

## المرحلة 1 — Supabase ✅

| # | الخطوة | الحالة |
|---|--------|--------|
| 1.1 | مشروع `rpcdbplmlfryajoonyzb` | ✅ |
| 1.2 | المفتاح العام في الكود | ✅ |
| 1.3 | الجداول الستة REST 200 | ✅ |
| 1.4 | Email Auth | ✅ مفعّل |
| 1.5 | Google Auth | ✅ مفعّل (اختياري) |
| 1.6 | Confirm email | ⚠️ ON (`mailer_autoconfirm=false`) |
| 1.7 | للتجربة الداخلية فقط: عطّل Confirm email | ⬜ اختياري |

لوحة Auth: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/auth/providers

---

## المرحلة 2 — Android → Play (اليوم)

| # | الخطوة | الحالة | من؟ |
|---|--------|--------|-----|
| 2.1 | AAB `1.0.5+6` | ✅ | `…/sabora-1.0.5-release.aab` |
| 2.2 | مفتاح التوقيع | ✅ | artifacts + PR #24 |
| 2.3 | إنشاء تطبيق Play Console | ⬜ | **سبوره** · `com.sabora.sabora` |
| 2.4 | لصق روابط الخصوصية/الشروط **بعد إصلاح 0.0** | ⬜ | |
| 2.5 | رفع AAB → **Internal testing** | ⬜ | |
| 2.6 | لقطات + أيقونة 512 | ✅ | `docs/store-screenshots/` |
| 2.7 | تصنيف المحتوى | ⬜ | تعليمي |
| 2.8 | مختبرون داخليون + اختبار الجهاز | ⬜ | انظر المرحلة 4 |
| 2.9 | بعد النجاح → Production | ⬜ | |

```text
AAB: /opt/cursor/artifacts/android-release/sabora-1.0.5-release.aab
Key: /opt/cursor/artifacts/android-release/sabora-android-signing-key.zip
```

---

## المرحلة 3 — iOS → App Store (Mac)

| # | الخطوة | الحالة |
|---|--------|--------|
| 3.1 | Mac + Xcode + CocoaPods | ⬜ |
| 3.2 | Apple Developer + Team | ⬜ |
| 3.3 | `open ios/Runner.xcworkspace` → Team | ⬜ |
| 3.4 | `DEVELOPMENT_TEAM=XXX ./scripts/build_ios_release.sh` | ⬜ |
| 3.5 | Transporter → App Store Connect | ⬜ |
| 3.6 | TestFlight | ⬜ |
| 3.7 | Submit for Review | ⬜ بعد استقرار الاختبار |

---

## المرحلة 4 — اختبار قبول (جهاز حقيقي)

| # | السيناريو | ⬜ |
|---|-----------|---|
| 4.1 | Onboarding | |
| 4.2 | تسجيل حساب + دخول | |
| 4.3 | مزامنة مع JWT | |
| 4.4 | إعجاب / نقاش / رد | |
| 4.5 | تقدّم دورة لا يُصفَّر بعد Sync | |
| 4.6 | Offline ثم العودة | |
| 4.7 | روابط قانونية/Snapchat | |
| 4.8 | بدون تعطّل 10 دقائق | |

---

## المرحلة 5 — الإطلاق العام

| # | الخطوة | ⬜ |
|---|--------|---|
| 5.1 | Play → Production | |
| 5.2 | App Store → Review | |
| 5.3 | إعادة Confirm email إن عُطّل للتجربة | |
| 5.4 | المستودع يبقى **Private** | |

---

## نتيجة الفحص الآلي اليوم

| العنصر | النتيجة |
|--------|---------|
| كود 1.0.5+6 | ✅ |
| Supabase جداول + Email | ✅ |
| Confirm email | ⚠️ مطلوب |
| روابط قانونية عامة | ❌ 404 — **أصلح قبل Play** |
| AAB Android | ✅ جاهز |
| IPA | ❌ Mac |
| رفع المتاجر | ⬜ أنت |

### ترتيب تنفيذك الآن

1. أصلح روابط الخصوصية/الشروط (مرحلة 0)  
2. ادمج PRs #24 ثم #23 ثم #25  
3. ارفع AAB إلى Play Internal testing  
4. على Mac: ابنِ IPA → TestFlight  
5. اختبر المرحلة 4  
6. أطلق Production  
