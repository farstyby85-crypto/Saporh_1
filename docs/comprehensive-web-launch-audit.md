# فحص شامل — جاهزية النشر على الويب (سبوره `1.0.5+6`)

**التاريخ:** 2026-08-05  
**النطاق:** نشر ويب + أمان العميل + مصادقة + أوفلاين + أداء + واجهات  
**الطريقة:** مراجعة مصدر `lib/`، `web/`، `public/`، المانيفستات، السكربتات، ونتائج بناء ويب سابقة  
**مرجع مكمّل:** [`flutter-web-readiness-audit.md`](flutter-web-readiness-audit.md) · [`server-env.md`](server-env.md)

---

## الخلاصة التنفيذية

| المحور | الحكم |
|--------|--------|
| 1) أسرار مدمجة (Hardcoded Secrets) | **حرج جزئياً** — لا `service_role` في الشجرة؛ لكن keystore Android لا يزال في تاريخ Git |
| 2) حماية API / SSL-TLS | **جاهز** — HTTPS فقط؛ بدون pinning (اختياري) |
| 3) الصلاحيات | **جاهز 100%** — Internet + Network State فقط |
| 4) المصادقة والتخزين الآمن | **جاهز على الموبايل** / **عالي على الويب** (قيود المتصفح) |
| 5) طباعة Debug في Release | **جاهز 100%** — لا `print`؛ كل `debugPrint` تحت `kDebugMode` |
| 6) تسريب ذاكرة / استعلامات غير محسّنة | **متوسط–عالي** — سحب جداول كاملة + N+1 في المزامنة |
| 7) معالجة الأخطاء / منع الانهيار | **جاهز** مع فجوة: لا Sentry عن بُعد |
| 8) وضع عدم الاتصال | **جاهز على الموبايل** / **متوسط على الويب** (fail-open) |
| 9) توافق الشاشات والاتجاهات | **جاهز** مع حالات overflow متوسطة |
| 10) الإصدار في ملفات الإعداد | **جاهز** (`1.0.5+6`) مع mismatch في RunnerTests |
| 11) روابط الإنتاج vs التطوير | **جاهز** — لا localhost في `lib/` |

### جاهزية نشر الويب كمنتج

| البند | الحالة |
|-------|--------|
| بناء Flutter Web محلياً (`build_website.sh` + COOP/COEP) | ✅ يعمل |
| نشر تلقائي لـ `public/` مع الرؤوس الأمنية | ❌ غير موجود (Pages تنشر legal فقط) |
| تحميل APK من الموقع | ❌ ملف LFS pointer (133 بايت) بدون smudge |
| جلسة المستخدم على الويب | ⚠️ أضعف من الموبايل |
| قاعدة محلية على الويب | ⚠️ in-memory (تُفقد عند التحديث) |

**حكم النشر على الويب الآن:** مناسب كـ **معاينة / موقع تسويقي + تجربة تطبيق** بعد إصلاح W1+W2.  
**غير مكتمل 100%** كمنتج ويب دائم (جلسة + قاعدة محلية + استضافة إنتاج).

---

## 1) كشف المفاتيح والأسرار (Hardcoded Secrets)

### Critical — إصلاح فوري

| ID | المشكلة | الدليل | الإجراء |
|----|---------|--------|---------|
| **C1** | كلمات مرور + keystore توقيع Android ما زالت في **تاريخ Git** (المستودع عام) | commit تاريخي `b0d541a`: `android/signing/key.properties` بكلمات `sabora-release-store` / `sabora-release-key` + ملفات `.keystore`/`.p12` | 1) Play App Signing → Reset upload key 2) توليد keystore جديد بكلمات قوية 3) اختياري: `git filter-repo` لمسح التاريخ |

### High

| ID | المشكلة | الإجراء |
|----|---------|---------|
| **H1** | `android/key.properties` محلي (gitignored) ما زال يستخدم نفس كلمات السر المسربة | تدوير فوري ومواءمة مع C1 |

### OK (لا أسرار خادم في الشجرة الحالية)

| العنصر | الحالة |
|--------|--------|
| `SUPABASE_SERVICE_ROLE_KEY` حقيقي | غير موجود |
| `DATABASE_URL` بكلمة مرور حقيقية | غير موجود (قالب فقط في `.env.server.example`) |
| AWS / Firebase / private PEM | غير موجود |
| `.env` / `.env.local` / `.env.server` في Git | مستثناة عبر `.gitignore` |
| مفتاح العميل `sb_publishable_…` في `SupabaseConfig` | **متوقع وعام** (anon/publishable) — محمي بـ RLS |
| رفض `service_role` في العميل | `lib/sync/supabase_config.dart` + اختبارات `test/supabase_config_secrets_test.dart` |

```dart
// lib/sync/supabase_config.dart — السلوك الصحيح
static bool looksLikeServiceRoleKey(String key) {
  // يرفض service_role / sb_secret_ / JWT role=service_role
}
```

---

## 2) حماية مسارات API وتشفير النقل (SSL/TLS)

| فحص | نتيجة | مسار |
|-----|--------|------|
| عنوان API الإنتاج | `https://rpcdbplmlfryajoonyzb.supabase.co` فقط | `supabase_config.dart` |
| استدعاءات `http://` في `lib/` | **لا يوجد** | — |
| Android cleartext | `cleartextTrafficPermitted="false"` | `network_security_config.xml` |
| iOS ATS bypass | غير مفعّل | `Info.plist` |
| حماية الكتابة | RLS + JWT عبر Supabase Auth | `supabase/setup_all.sql` |
| Certificate Pinning | غير مطبّق | اختياري |

### مقترح تحسين (اختياري)

```dart
// لا تُغيّر HttpClient لقبول شهادات سيئة أبداً.
// للـ pinning لاحقاً: استخدم حزمة pinning على مسار REST فقط إن تطلب نموذج التهديد ذلك.
```

| Sev | ID | ملاحظة |
|-----|-----|--------|
| **OK** | S1 | HTTPS إلزامي + cleartext مغلق |
| **Medium** | S2 | لا pinning |
| **Medium** | S3 | على الويب: فحص الاتصال يعيد `true` دائماً (`connectivity_service.dart:69`) |

---

## 3) صلاحيات التطبيق (Permissions)

| المنصة | الصلاحيات | غير ضرورية؟ |
|--------|-----------|-------------|
| Android | `INTERNET`, `ACCESS_NETWORK_STATE` فقط | لا |
| iOS | لا Camera/Location/Mic/Photos usage strings | لا |
| Web | لا Permissions-Policy حسّاسة | لا |
| Android backup | `allowBackup="false"` + data extraction rules | جيد |

| Sev | ID | إصلاح مقترح |
|-----|-----|-------------|
| **OK** | P1 | سطح الصلاحيات أدنى ما يلزم |
| **Medium** | P2 | احذف `http` من `LSApplicationQueriesSchemes` في iOS (كل الروابط HTTPS) |

---

## 4) المصادقة والتخزين الآمن محلياً

### الموبايل — جاهز

| آلية | التنفيذ |
|------|---------|
| جلسة Supabase | `SecureSessionLocalStorage` → `FlutterSecureStorage` |
| iOS | Keychain `first_unlock` |
| Android | AES-GCM عبر Keystore |
| كلمات المرور | لا تُخزَّن محلياً؛ تُرسل لـ Supabase فقط مع `obscureText` |
| SharedPreferences للأسرار | **غير مستخدم** في `lib/` |

### الويب — فجوات

| Sev | ID | المشكلة | مقترح |
|-----|-----|---------|--------|
| **High** | A1 | على الويب، `flutter_secure_storage` يعتمد نموذجاً أضعف (مفتاح في `localStorage` إن لم تُضبط `WebOptions`) | عطّل إبقاء الجلسة على الويب، أو اضبط `WebOptions` + اعتبر الويب معاينة؛ اعتمد مزامنة سحابية بعد كل تسجيل دخول |
| **High** | A2 | SQLite على الويب **in-memory** (`app_database.dart`) → فقدان التقدم المحلي عند إعادة التحميل | وثّق كـ demo، أو فعّل مساراً persistently عند استقراره |

```dart
// مقترح: عدم إبقاء الجلسة على الويب إن كان المنتج APK-first
static const _storage = FlutterSecureStorage(
  aOptions: AndroidOptions(),
  iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  // webOptions: WebOptions(...),  // إن لزم الإبقاء
);
```

---

## 5) طباعة Debug / تسريب بيانات في Release

| مقياس | العدد في `lib/` |
|-------|-----------------|
| `print(` | **0** |
| `debugPrint(` | ~27 |
| غير محمية بـ `kDebugMode` | **0** |
| `console.*` في HTML/JS الخاص بالتطبيق | **0** (ما عدا vendor `sqflite_sw.js`) |

**حكم: جاهز 100%** — لا حاجة لإزالة طباعة من مسار Release.

`CrashReporter` يُنقّي كلمات المرور/التوكنات قبل الكتابة المحلية.

---

## 6) الذاكرة والأداء (Memory / Unoptimized Queries)

| Sev | ID | المشكلة | المسار | مقترح |
|-----|-----|---------|--------|--------|
| **High** | M1 | سحب جداول كاملة بدون فلاتر زمنية/ملكية: `.select().range(from,to)` | `supabase_sync_service.dart` `_pullTable` | أضف `updated_at` cursor / مزامنة تزايدية / حد أعلى مع `limit` حسب المستخدم |
| **Medium** | M2 | N+1: استعلامات `existing` لكل صف أثناء الكتابة؛ حلقات progress | نفس الملف | upsert دفعي / خريطة محلية مسبقة |
| **Medium** | M3 | تبديل التبويب يعيد بناء الصفحة (`ValueKey` + `AnimatedSwitcher`) | `shell_screen.dart` | `IndexedStack` للإبقاء على الحالة |
| **OK** | M4 | `StreamSubscription` تُلغى؛ Controllers تُتلف في الشاشات الرئيسية | متعددة | — |
| **OK** | M5 | لا `Timer.periodic` بلا حدود؛ لا `setState` في حلقات ضيقة | — | — |

### مقترح لمزامنة تزايدية (مختصر)

```dart
// بدل:
// await _client.from(table).select().range(from, to);
// إلى:
await _client
  .from(table)
  .select()
  .gt('updated_at', lastSyncedIso)
  .order('updated_at')
  .range(from, to);
```

---

## 7) معالجة الأخطاء ومنع الانهيار

| آلية | الحالة | المسار |
|------|--------|--------|
| `runZonedGuarded` | ✅ | `main.dart` |
| `FlutterError.onError` | ✅ | → `CrashReporter` |
| `PlatformDispatcher.instance.onError` | ✅ | يعيد `true` |
| فشل الإقلاع → واجهة آمنة | ✅ | `_StartupErrorApp` |
| أخطاء الشاشات → `AsyncErrorView` / SnackBar | ✅ | home/discussions/profile… |
| إبلاغ أعطال عن بُعد (Sentry) | ❌ معرّف في `.env.server.example` وغير موصول | `crash_reporter.dart` |

| Sev | ID | إصلاح |
|-----|-----|--------|
| **High** (تشغيلي) | E1 | وصّل Sentry/Crashlytics في Release |
| **Medium** | E2 | تجنّب `as String` القسرية على صفوف بعيدة؛ استخدم parsing آمن |
| **OK** | E3 | طبقة الأخطاء العامة تمنع الانهيار الصامت غير المعالج |

---

## 8) حالة عدم الاتصال (Offline)

### الموبايل — جاهز

- يبدأ **fail-closed** (offline حتى نجاح الفحص)
- فحص HTTPS حقيقي إلى `/rest/v1/`
- بانر + رسائل عربية + مزامنة عند العودة
- المصادقة والمزامنة تُحظران بدون شبكة؛ القراءة المحلية تستمر

### الويب — فجوات

| Sev | ID | المشكلة | مقترح |
|-----|-----|---------|--------|
| **Medium** | O1 | `if (kIsWeb) return true` → لا كشف انقطاع حقيقي | `fetch` HEAD إلى Supabase من الويب |
| **Medium** | O2 | لا outbox UI — المنشورات الأوفلاين تبدو «حية» محلياً فقط | شارة «بانتظار المزامنة» |
| **OK** | O3 | مسار الموبايل fail-closed + رسائل واضحة | — |

```dart
// مقترح لمسار الويب في ConnectivityService
Future<bool> _hasInternetReachability() async {
  if (kIsWeb) {
    try {
      final res = await http.head(Uri.parse('${SupabaseConfig.url}/rest/v1/'))
          .timeout(const Duration(seconds: 3));
      return res.statusCode > 0 && res.statusCode < 600;
    } catch (_) {
      return false;
    }
  }
  // ... native HttpClient path
}
```

---

## 9) توافق الشاشات والنصوص والاتجاهات

| آلية | الحكم |
|------|--------|
| RTL عربي + خط Cairo | ✅ |
| قفل Portrait | ✅ (سياسة منتج) |
| `textScaler.clamp(0.9–1.25)` | ✅ |
| هاتف: `NavigationBar` / جهاز لوحي: `NavigationRail` | ✅ |
| Onboarding: `LayoutBuilder` + تمرير | ✅ |

| Sev | ID | المشكلة | مقترح |
|-----|-----|---------|--------|
| **Medium** | R1 | رأس بلاطة النقاش: `timeAgo` قد يفيض على شاشات ضيقة | `Flexible` / سطر ثانٍ |
| **Medium** | R2 | عنوان الدورة/التحية في الرئيسية بلا `maxLines` | `maxLines: 2, overflow: ellipsis` |
| **OK** | R3 | RTL + clamp + breakpoints في `responsive.dart` | — |

```dart
// مثال إصلاح R2
Text(
  course.title,
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
)
```

---

## 10) رقم الإصدار (Version Code & Name)

| المصدر | القيمة |
|--------|--------|
| `pubspec.yaml` | `1.0.5+6` |
| Android `versionName` / `versionCode` | `1.0.5` / `6` (من Flutter) |
| iOS Runner | عبر `FLUTTER_BUILD_*` → متوافق |
| `public/app/version.json` | `1.0.5` / build `6` |
| **RunnerTests** | `1.0.4` / `5` ⚠️ |

| Sev | ID | إصلاح |
|-----|-----|--------|
| **Medium** | V1 | ارفع `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION` لهدف RunnerTests إلى `1.0.5`/`6` |
| **OK** | V2 | أهداف التطبيق متوافقة |

---

## 11) روابط Staging / Localhost vs الإنتاج

| فحص | نتيجة |
|-----|--------|
| `localhost` / `127.0.0.1` / `10.0.2.2` في `lib/` | **لا يوجد** |
| عنوان Supabase الإنتاج مدمج كافتراضي | ✅ `https://rpcdbplmlfryajoonyzb.supabase.co` |
| روابط قانونية (Telegraph) | HTTPS إنتاج |
| `http://127.0.0.1` في سكربتات المعاينة فقط | ✅ مقصود محلياً (`serve_*.sh`) |
| سيرفر staging منفصل في العميل | **غير موجود** |

**حكم: جاهز 100%** لمسار API الإنتاج في التطبيق.

---

## نشر الويب — فجوات حرجة للمنتج

| Sev | ID | المشكلة | إصلاح مقترح |
|-----|-----|---------|-------------|
| **High** | W1 | `public/downloads/sabora.apk` = مؤشر Git LFS (133 بايت) وليس APK | `git lfs pull` في CI قبل النشر، أو انسخ APK حقيقي + افحص magic `PK` والحجم في `build_website.sh` |
| **High** | W2 | `.github/workflows/deploy-pages.yml` ينشر privacy/terms فقط — **ليس** `public/` ولا رؤوس COOP/COEP | انشر `public/` على Cloudflare/Netlify/Pages مع رؤوس `serve_website.py` |
| **Medium** | W3 | لا CSP | أضف CSP يسمح بـ `'self'` + أصل Supabase + `wasm`/`worker`/`blob:` |
| **Medium** | W4 | قاعدة ويب ephemeral | وثّق أو فعّل persistence |
| **OK** | W5 | `build_website.sh` + تعطيل PWA SW عمداً + dynamic `<base>` + BasicWebWorker | أبقِه |

### رؤوس مطلوبة على استضافة الإنتاج

```
Cross-Origin-Opener-Policy: same-origin
Cross-Origin-Embedder-Policy: credentialless
Cross-Origin-Resource-Policy: cross-origin
```

(مطابقة `scripts/serve_website.py`)

### بوابة فحص APK مقترحة

```bash
# داخل scripts/build_website.sh بعد النسخ
APK="public/downloads/sabora.apk"
if ! file "$APK" | grep -qi 'Zip archive\|Android'; then
  echo "ERROR: $APK is not a real APK (Git LFS pointer?)" >&2
  exit 1
fi
```

---

## قائمة الإصلاح الفوري (Critical / High)

رتّب التنفيذ بهذا الترتيب قبل اعتبار النشر «إنتاجاً»:

1. **C1 / H1** — تدوير مفتاح توقيع Android (تاريخ Git + محلي).  
2. **W1** — إصلاح تسليم APK (LFS smudge أو بناء CI).  
3. **W2** — استضافة `public/` مع COOP/COEP.  
4. **A1 / A2** — سياسة جلسة وقاعدة الويب (معاينة فقط أو hardening).  
5. **M1** — مزامنة تزايدية بدل سحب الجداول كاملة.  
6. **E1** — Sentry/Crashlytics في Release.  
7. **O1** — فحص اتصال حقيقي على الويب.

---

## نقاط مكتملة وجاهزة 100%

| # | البند |
|---|--------|
| ✅ | لا `service_role` / DATABASE_URL حقيقي في الشجرة أو أصول العميل |
| ✅ | عزل أسرار الخادم عبر `.env.server` + `docs/server-env.md` |
| ✅ | HTTPS فقط + منع cleartext Android + ATS افتراضي iOS |
| ✅ | صلاحيات أدنى (Internet + Network State) |
| ✅ | تخزين جلسة آمن على iOS/Android |
| ✅ | كلمات المرور لا تُطبع ولا تُحفظ محلياً |
| ✅ | لا `print` في `lib/`؛ `debugPrint` محمي بـ `kDebugMode` |
| ✅ | معالجات أخطاء عامة تمنع انهياراً غير ملتقط |
| ✅ | Offline fail-closed على الموبايل مع رسائل عربية |
| ✅ | RTL + Cairo + text scale clamp + قفل portrait + tablet rail |
| ✅ | إصدار التطبيق موحّد `1.0.5+6` (ما عدا RunnerTests) |
| ✅ | لا روابط localhost/staging في كود العميل |
| ✅ | R8 minify + shrink resources لنسخة Android Release |
| ✅ | RLS على الكتابة؛ العميل publishable فقط |

---

## درجة الجاهزية التقريبية

| الهدف | الدرجة |
|-------|--------|
| أمان شجرة الكود الحالية (بدون تاريخ Git) | ~90% |
| نشر متاجر (Android/iOS) بعد تدوير المفتاح | ~85% (راجع تدقيقات المتجر السابقة) |
| **نشر ويب إنتاج كامل** | **~65%** — يعيقه W1/W2/A1/A2/O1 |
| معاينة ويب محلية عبر `serve_website.sh` | ~90% |

---

## أوامر تحقق سريعة

```bash
./scripts/check_no_server_secrets.sh
flutter test test/supabase_config_secrets_test.dart
./scripts/build_website.sh
./scripts/serve_website.sh
# ثم افتح / و /app/ وتحقق من حجم APK الحقيقي
file public/downloads/sabora.apk
```
