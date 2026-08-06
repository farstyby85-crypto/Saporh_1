# فحص شامل محدّث — جاهزية النشر على الويب (سبوره `1.0.5+6`)

**التاريخ:** 2026-08-06  
**الفرع المفحوص:** `cursor/audit-fixes-web-828d`  
**الحالة:** بعد تطبيق إصلاحات التدقيق السابق + نسخة تجريبية للموقع  
**الطريقة:** مراجعة مصدر `lib/`، المنصات، `web/`، `public/`، السكربتات، والـ workflows

---

## الخلاصة التنفيذية

| الحكم | النسبة |
|--------|--------|
| جاهزية **الموقع** للنشر (هبوط + `/app/` + أمان أساسي) | **~90%** |
| جاهزية ويب كمنتج دائم (جلسة/قاعدة محلية مستمرة) | **~80%** |
| جاهزية متاجر (Android) دون تدوير المفتاح | **معلّق** بسبب تاريخ Git |

| المحور | الحكم |
|--------|--------|
| 1) أسرار مدمجة | ⚠️ Critical في **تاريخ Git** فقط — الشجرة الحالية نظيفة |
| 2) API / SSL-TLS | ✅ جاهز 100% |
| 3) الصلاحيات | ✅ جاهز 100% |
| 4) مصادقة + تخزين آمن | ✅ جاهز (ويب: جلسة مؤقتة عمداً) |
| 5) طباعة Debug في Release | ✅ جاهز 100% |
| 6) ذاكرة / استعلامات | ✅ جيد — Medium لتحسينات إضافية |
| 7) الأخطاء / الانهيار | ✅ جاهز — Sentry ينتظر DSN |
| 8) الأوفلاين | ✅ جاهز 100% (ويب + موبايل) |
| 9) الشاشات / RTL | ✅ جاهز — Medium طفيف |
| 10) رقم الإصدار | ✅ التطبيق 1.0.5+6 — Medium في صفحات الخصوصية |
| 11) روابط الإنتاج | ✅ جاهز 100% |

---

## 1) كشف المفاتيح والأسرار (Hardcoded Secrets)

### Critical — إصلاح فوري (تشغيلي)

| ID | المشكلة | الدليل | الإجراء |
|----|---------|--------|---------|
| **C1** | كلمات مرور + keystore توقيع Android ما زالت في **تاريخ Git** العام | commit `b0d541a` | تدوير upload key في Play Console + كلمات جديدة؛ اختياري `git filter-repo` |

### الشجرة الحالية — OK

| العنصر | الحالة |
|--------|--------|
| `service_role` حقيقي | غير موجود |
| `DATABASE_URL` بكلمة مرور | قالب فقط في `.env.server.example` |
| مفتاح العميل publishable | `sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad` — عام ومتوقع |
| رفض `service_role` في العميل | `lib/sync/supabase_config.dart` |
| فحص التسريب | `./scripts/check_no_server_secrets.sh` → ✅ |

```text
# المفتاح العام (آمن للعميل)
SUPABASE_ANON_KEY=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad
SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co
```

---

## 2) حماية API وتشفير النقل (SSL/TLS)

| فحص | نتيجة |
|-----|--------|
| عنوان API | `https://rpcdbplmlfryajoonyzb.supabase.co` فقط |
| `http://` / localhost في `lib/` | لا يوجد |
| Android cleartext | `cleartextTrafficPermitted="false"` |
| iOS ATS bypass | غير مفعّل |
| CSP connect-src | يسمح بـ Supabase + Sentry |
| RLS | الكتابة محمية بـ JWT / `auth.uid()` |

**حكم: جاهز 100%**

مقترح اختياري (ليس حاجزاً): Certificate Pinning إن تطلب نموذج التهديد.

---

## 3) صلاحيات التطبيق (Permissions)

| المنصة | الصلاحيات |
|--------|-----------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط |
| iOS | لا Camera/Location/Mic/Photos |
| Web | لا أذونات حسّاسة؛ CSP مضبوط |

**حكم: جاهز 100%** — لا صلاحيات غير ضرورية.

Medium: إضافة `PrivacyInfo.xcprivacy` على مستوى التطبيق قبل رفع App Store إن طلبت Apple.

---

## 4) المصادقة والتخزين الآمن

| المنصة | الآلية | الحكم |
|--------|--------|--------|
| iOS | Keychain عبر `FlutterSecureStorage` | ✅ |
| Android | Keystore AES-GCM | ✅ |
| Web | `MemorySessionLocalStorage` (لا إبقاء JWT في localStorage) | ✅ أأمن؛ الجلسة تُفقد عند التحديث عمداً |
| كلمات المرور | لا تُحفظ محلياً | ✅ |

```dart
// lib/sync/secure_session_storage.dart
LocalStorage createSessionLocalStorage() {
  if (kIsWeb) return MemorySessionLocalStorage();
  return SecureSessionLocalStorage();
}
```

---

## 5) طباعة Debug في Release

| مقياس | النتيجة |
|-------|---------|
| `print(` في `lib/` | **0** |
| `debugPrint` | موجودة ومغلّفة بـ `kDebugMode` |
| تسريب توكنات في CrashReporter | يُنقَّى قبل الكتابة |

**حكم: جاهز 100%**

---

## 6) الذاكرة والأداء

| البند | الحالة |
|------|--------|
| مزامنة تزايدية `updated_at` / `last_sync_at` | ✅ مطبّقة |
| `IndexedStack` للتبويبات | ✅ |
| Controllers / Subscriptions | تُتلف بشكل عام ✅ |

### Medium — تحسينات مقترحة

| ID | المشكلة | مقترح |
|----|---------|--------|
| M-soft | Soft-pull لا يحدّث `last_sync_at` | استدعِ `_setLastSync` بعد soft-pull ناجح |
| M-idx | لا فهارس على `updated_at` في SQL | `CREATE INDEX IF NOT EXISTS idx_posts_updated ON posts(updated_at);` (وباقي الجداول) |
| M-mutex | تداخل محتمل syncNow / soft-pull | قفل بسيط `bool _syncing` |

---

## 7) معالجة الأخطاء ومنع الانهيار

| آلية | الحالة |
|------|--------|
| `runZonedGuarded` + `FlutterError` + `PlatformDispatcher` | ✅ |
| واجهة فشل الإقلاع | ✅ |
| `CrashReporter` محلي + تنقية | ✅ |
| `sentry_flutter` موصول في الكود | ✅ |
| `SENTRY_DSN` الحقيقي | ❌ غير مضبوط |

```bash
# للتفعيل
# في .env.local:
SENTRY_DSN=https://YOUR_KEY@oXXXX.ingest.sentry.io/PROJECT_ID
./scripts/build_website.sh
```

**حكم: جاهز تقنياً؛ المراقبة عن بُعد اختيارية حتى لصق DSN.**

---

## 8) حالة عدم الاتصال (Offline)

| البند | الحالة |
|------|--------|
| Fail-closed حتى نجاح الفحص | ✅ |
| فحص HTTPS حقيقي (ويب + موبايل عبر `package:http`) | ✅ |
| حظر مصادقة/مزامنة عند الأوفلاين | ✅ |
| بانر ورسائل عربية | ✅ |

**حكم: جاهز 100%**

---

## 9) توافق الشاشات والنصوص

| آلية | الحكم |
|------|--------|
| RTL + Cairo + text scale clamp | ✅ |
| Tablet NavigationRail / هاتف NavigationBar | ✅ |
| Portrait lock | ✅ |
| overflow (home/discussions) | ✅ مُعالَج |

Medium: بعض نصوص الإعدادات/الخطوات بلا `maxLines` — خطر منخفض.

---

## 10) رقم الإصدار

| المصدر | القيمة |
|--------|--------|
| `pubspec.yaml` | `1.0.5+6` ✅ |
| Android / iOS Runner / RunnerTests | `1.0.5` / `6` ✅ |
| `public/app/version.json` | متوافق ✅ |
| صفحات الخصوصية `1.0.0` | ⚠️ Medium — حدّث إلى `1.0.5+6` |

---

## 11) روابط Staging / Localhost vs الإنتاج

| فحص | نتيجة |
|-----|--------|
| localhost في `lib/` | لا يوجد |
| API الإنتاج | Supabase HTTPS أعلاه |
| localhost في سكربتات المعاينة فقط | مقصود |

**حكم: جاهز 100%**

---

## نشر الويب — الوضع الحالي

| البند | الحالة |
|------|--------|
| `public/` (هبوط + `/app/` + تنزيلات) | ✅ |
| APK اختياري (يظهر عند توفر ملف حقيقي) | ✅ (~52MB موجود) |
| CSP / COOP عبر `_headers` + meta | ✅ |
| `deploy-website.yml` | ✅ |
| نسخة تجريبية (`PREVIEW_MODE` + شريط تحذير) | ✅ |
| تعارض workflow قانوني `deploy-pages.yml` قد يOverwrite الموقع | ⚠️ **High** |
| GH Pages لا يطبّق `_headers` تلقائياً | Medium — فضّل Cloudflare/Netlify |

### إصلاح مقترح لتعارض Pages

```yaml
# في deploy-pages.yml: إمّا تعطيله، أو جعله يعيد توجيه النشر إلى public/
# وخُطّة concurrency موحّدة مع deploy-website.yml
concurrency:
  group: website-pages
  cancel-in-progress: true
```

---

## قائمة الإصلاح الفوري (Critical / High)

1. **C1** — تدوير مفتاح توقيع Android (Play Console) بسبب تاريخ Git.  
2. **W-deploy** — توحيد/تعطيل `deploy-pages.yml` حتى لا يمسح موقع `public/`.  
3. **Sentry** — لصق `SENTRY_DSN` الحقيقي إن رغبت بمراقبة الأعطال (اختياري للإطلاق).  
4. **استضافة** — دمج الفرع + تفعيل Pages أو Cloudflare ونشر الرابط العام.

---

## نقاط مكتملة وجاهزة 100%

| # | البند |
|---|--------|
| ✅ | لا أسرار خادم في الشجرة الحالية / أصول العميل |
| ✅ | HTTPS فقط + cleartext مغلق + ATS افتراضي |
| ✅ | صلاحيات دنيا |
| ✅ | تخزين جلسة آمن موبايل + ephemeral ويب |
| ✅ | لا `print`؛ `debugPrint` تحت `kDebugMode` |
| ✅ | معالجات أخطاء عامة + CrashReporter |
| ✅ | Offline fail-closed مع فحص حقيقي على الويب |
| ✅ | مزامنة تزايدية + IndexedStack |
| ✅ | RTL + إصدار التطبيق `1.0.5+6` |
| ✅ | روابط الإنتاج فقط في العميل |
| ✅ | تحميل أندرويد اختياري + نسخة تجريبية محلية |

---

## أوامر تحقق

```bash
./scripts/check_no_server_secrets.sh
flutter test
./scripts/build_website_preview.sh
./scripts/serve_website.sh
# http://127.0.0.1:8080/     الهبوط
# http://127.0.0.1:8080/app/ التطبيق
```

---

## الخلاصة

الموقع **جاهز تقريباً للانطلاق (~90%)**.  
ما يعيق الإطلاق العام ليس ثغرات في كود العميل الأساسية، بل:

1. قرار تشغيلي: دمج/نشر على استضافة  
2. منع تعارض workflow صفحات القانونية  
3. تدوير مفتاح Android (للمتجر/الثقة، لا لتشغيل الويب نفسه)  
4. Sentry DSN اختياري للمراقبة
