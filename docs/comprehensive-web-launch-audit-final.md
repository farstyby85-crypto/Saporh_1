# فحص شامل نهائي — جاهزية النشر على الويب (سبوره `1.0.5+6`)

**التاريخ:** 2026-08-08  
**الأساس:** `main` بعد دمج PR #39 (إصلاحات التدقيق)  
**الطريقة:** مراجعة `lib/`، المنصات، `web/`، `public/`، workflows، وسكربتات الأمان

---

## الخلاصة التنفيذية

| الهدف | الجاهزية |
|--------|----------|
| موقع ويب للانطلاق (هبوط + `/app/` + أمان أساسي) | **~88–92%** |
| ويب كمنتج دائم (جلسة/قاعدة مستمرة بعد التحديث) | **~78–82%** |
| متجر Android دون تدوير المفتاح | **معلّق** (تاريخ Git) |

| # | المحور | الحكم |
|---|--------|--------|
| 1 | أسرار مدمجة | ⚠️ Critical في **تاريخ Git** — الشجرة الحالية نظيفة |
| 2 | API / SSL-TLS | ✅ جاهز 100% |
| 3 | الصلاحيات | ✅ جاهز 100% |
| 4 | مصادقة + تخزين آمن | ✅ جاهز (ويب: جلسة مؤقتة عمداً) |
| 5 | طباعة Debug في Release | ✅ جاهز 100% |
| 6 | ذاكرة / استعلامات | ✅ جيد — Medium لتحسينات |
| 7 | الأخطاء / الانهيار | ✅ جاهز — Sentry ينتظر DSN |
| 8 | الأوفلاين | ✅ جاهز 100% |
| 9 | الشاشات / RTL | ✅ جاهز — Medium طفيف |
| 10 | رقم الإصدار | ✅ التطبيق 1.0.5+6 — Medium في privacy |
| 11 | روابط الإنتاج | ✅ جاهز 100% |

---

## 1) كشف المفاتيح والأسرار (Hardcoded Secrets)

### Critical — إصلاح فوري

| ID | المشكلة | الدليل | الإجراء |
|----|---------|--------|---------|
| **C1** | كلمات مرور + keystore توقيع Android ما زالت في **تاريخ Git** العام | commit `b0d541a` → حُذف لاحقاً لكن الـ blobs باقية | 1) Play Console → Request upload key reset 2) keystore جديد بكلمات ≥20 حرفاً 3) اختياري: `git filter-repo` |

### الشجرة الحالية — OK

| العنصر | الحالة |
|--------|--------|
| `service_role` / JWT secret / `DATABASE_URL` حقيقي | غير موجود في الملفات المتتبَّعة |
| مفتاح العميل publishable | `sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad` — عام ومتوقع |
| رفض `service_role` في العميل | `lib/sync/supabase_config.dart` + اختبارات |
| `.env` / `.env.server` في Git | مستثناة؛ القوالب فقط |
| فحص التسريب | `./scripts/check_no_server_secrets.sh` → ✅ |

```text
SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co
SUPABASE_ANON_KEY=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad
```

**Medium (تشغيلي):** `SENTRY_DSN` غير مضبوط — الكود جاهز؛ ضع القيمة في `.env.local` أو `--dart-define`.

---

## 2) حماية API وتشفير النقل (SSL/TLS)

| فحص | نتيجة | مسار |
|-----|--------|------|
| API الإنتاج | HTTPS Supabase فقط | `supabase_config.dart` |
| `http://` / localhost في `lib/` | لا يوجد | — |
| Android cleartext | `cleartextTrafficPermitted="false"` | `network_security_config.xml` |
| iOS ATS bypass | غير مفعّل | `Info.plist` |
| CSP connect-src | Supabase + Sentry | `web/index.html`, `public/_headers` |
| RLS | الكتابة محمية بـ JWT | `supabase/setup_all.sql` |

**حكم: جاهز 100%**  
مقترح اختياري: Certificate Pinning.

---

## 3) صلاحيات التطبيق (Permissions)

| المنصة | الصلاحيات |
|--------|-----------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط |
| iOS | لا Camera/Location/Mic/Photos |
| Web | لا أذونات حسّاسة + CSP |

**حكم: جاهز 100%**

```xml
<!-- اختياري لاحقاً: Permissions-Policy على الاستضافة -->
Permissions-Policy: camera=(), microphone=(), geolocation=()
```

---

## 4) المصادقة والتخزين الآمن

| المنصة | الآلية | الحكم |
|--------|--------|--------|
| iOS / Android | `FlutterSecureStorage` (Keychain / Keystore) | ✅ |
| Web | `MemorySessionLocalStorage` — لا JWT في localStorage | ✅ أأمن؛ تُفقد عند التحديث عمداً |
| كلمات المرور | `obscureText` + لا حفظ محلي + تحقق قوة | ✅ |

```dart
// lib/sync/secure_session_storage.dart
LocalStorage createSessionLocalStorage() {
  if (kIsWeb) return MemorySessionLocalStorage();
  return SecureSessionLocalStorage();
}
```

**High (منتج ويب دائم):** قاعدة SQLite على الويب in-memory (`app_database.dart`) — مناسبة للمعاينة؛ ليست تخزيناً دائماً.

---

## 5) طباعة Debug في Release

| مقياس | النتيجة |
|-------|---------|
| `print(` في `lib/` | **0** |
| `debugPrint` | كلها تحت `kDebugMode` |
| تنقية التوكنات في CrashReporter | ✅ |

**حكم: جاهز 100%**

---

## 6) الذاكرة والأداء

| البند | الحالة |
|------|--------|
| مزامنة تزايدية `updated_at` + `last_sync_at` | ✅ |
| `IndexedStack` للتبويبات | ✅ |
| Controllers / Realtime unbound | ✅ عموماً |

### Medium — مقترحات

| ID | المشكلة | مقترح |
|----|---------|--------|
| M1 | N+1: `query` لكل صف قبل الكتابة | تحميل دفعة `WHERE id IN (...)` ثم دمج |
| M2 | Soft-pull لا يحدّث `last_sync_at` | `_setLastSync` بعد soft-pull ناجح |
| M3 | لا فهارس `updated_at` في SQL | `CREATE INDEX IF NOT EXISTS idx_posts_updated ON posts (updated_at);` |

```dart
// بعد soft-pull ناجح:
await _setLastSync(DateTime.now().toUtc().toIso8601String());
```

---

## 7) معالجة الأخطاء ومنع الانهيار

| آلية | الحالة |
|------|--------|
| `runZonedGuarded` + `FlutterError` + `PlatformDispatcher` | ✅ |
| واجهة فشل الإقلاع | ✅ |
| `CrashReporter` + تنقية | ✅ |
| `sentry_flutter` موصول | ✅ |
| `SENTRY_DSN` الحقيقي | ❌ غير مضبوط |

```bash
# .env.local (لا يُرفع لـ Git)
SENTRY_DSN=https://YOUR_KEY@oXXXX.ingest.sentry.io/PROJECT_ID
./scripts/build_website.sh
```

**حكم: جاهز تقنياً؛ المراقبة عن بُعد اختيارية.**

---

## 8) حالة عدم الاتصال (Offline)

| البند | الحالة |
|------|--------|
| Fail-closed حتى نجاح الفحص | ✅ |
| فحص HTTPS عبر `package:http` (ويب + موبايل) | ✅ |
| حظر مصادقة/مزامنة عند الأوفلاين | ✅ |
| بانر ورسائل عربية | ✅ |

**حكم: جاهز 100%**

---

## 9) توافق الشاشات والنصوص

| آلية | الحكم |
|------|--------|
| RTL + Cairo + text scale clamp | ✅ |
| هاتف `NavigationBar` / لوحي `NavigationRail` | ✅ |
| Portrait lock | ✅ |
| overflow (home / discussions) | ✅ |

**Medium:** عناوين بعض بلاطات الدورات بلا `maxLines` — أضف:

```dart
Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis)
```

---

## 10) رقم الإصدار

| المصدر | القيمة |
|--------|--------|
| `pubspec.yaml` | `1.0.5+6` ✅ |
| Android / iOS Runner (+Tests) | متوافق ✅ |
| `public/app/version.json` | متوافق ✅ |
| صفحات الخصوصية | ⚠️ كانت تعرض `1.0.0` — يُحدَّث في هذا الفرع إلى `1.0.5+6` |

---

## 11) روابط Staging / Localhost vs الإنتاج

| فحص | نتيجة |
|-----|--------|
| localhost / staging في `lib/` | لا يوجد |
| API الإنتاج | `https://rpcdbplmlfryajoonyzb.supabase.co` |
| localhost في سكربتات المعاينة فقط | مقصود |

**حكم: جاهز 100%**

---

## نشر الويب

| البند | الحالة |
|------|--------|
| `public/` + `/app/` + تنزيلات اختيارية | ✅ |
| APK اختياري (`site.js` يخفي الزر إن غاب الملف) | ✅ — يحتاج `git lfs pull` لنسخة حقيقية |
| CSP / `_headers` + meta | ✅ |
| `deploy-website.yml` | ✅ |
| تعارض `deploy-pages.yml` (قانوني فقط) قد يمسح الموقع | ⚠️ **High** — يُعطَّل في هذا الفرع |
| GH Pages لا يطبّق `_headers` | Medium — فضّل Cloudflare/Netlify |

---

## قائمة الإصلاح الفوري (Critical / High)

1. **C1** — تدوير مفتاح توقيع Android (Play Console) بسبب تاريخ Git.  
2. **W1** — تعطيل/توحيد `deploy-pages.yml` حتى لا يOverwrite `public/` ← **مُعالَج في هذا الفرع**.  
3. **W2** — دمج PR + تفعيل استضافة عامة (Pages أو Cloudflare).  
4. **W3** — `git lfs pull` لنشر APK حقيقي إن رغبت بزر التحميل.  
5. **Sentry** — لصق `SENTRY_DSN` الحقيقي (اختياري).  
6. **منتج ويب دائم** — وثّق أن الويب معاينة (جلسة/DB مؤقتة) أو فعّل تخزيناً دائماً لاحقاً.

---

## نقاط مكتملة وجاهزة 100%

| # | البند |
|---|--------|
| ✅ | لا أسرار خادم في الشجرة / أصول العميل |
| ✅ | HTTPS فقط + cleartext مغلق + ATS افتراضي |
| ✅ | صلاحيات دنيا |
| ✅ | تخزين جلسة آمن موبايل + ephemeral ويب |
| ✅ | لا `print`؛ `debugPrint` تحت `kDebugMode` |
| ✅ | معالجات أخطاء عامة + CrashReporter + Sentry موصول |
| ✅ | Offline fail-closed مع فحص حقيقي على الويب |
| ✅ | مزامنة تزايدية + IndexedStack |
| ✅ | RTL + إصدار التطبيق `1.0.5+6` |
| ✅ | روابط الإنتاج فقط في العميل |
| ✅ | تحميل أندرويد اختياري + مسار بناء موقع |

---

## أوامر تحقق

```bash
./scripts/check_no_server_secrets.sh
flutter test
./scripts/build_website.sh          # أو build_website_preview.sh للتجريبي
./scripts/serve_website.sh
# http://127.0.0.1:8080/
# http://127.0.0.1:8080/app/
```

---

## الخلاصة

الكود **جاهز تقريباً لنشر الموقع**. ما تبقّى للانطلاق العام:

1. دمج هذا الفرع / تعطيل workflow القانوني المتعارض  
2. تفعيل الاستضافة العامة  
3. تدوير مفتاح Android (ثقة/متجر)  
4. Sentry DSN اختياري  

ليست هناك ثغرات حرجة جديدة في شجرة العميل الحالية بخلاف تسريب التوقيع التاريخي.
