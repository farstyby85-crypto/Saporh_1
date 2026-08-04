# فحص شامل جاهزية النشر — سبوره / Sabora `1.0.5+6`

**التاريخ:** 2026-08-04  
**الفرع المفحوص:** `main` (HEAD عند الفحص) + شجرة العمل  
**Bundle / applicationId:** `com.sabora.sabora`  
**الإصدار:** `1.0.5+6` (versionName `1.0.5` · versionCode `6`)  
**المستودع:** **PUBLIC**  
**Supabase:** `https://rpcdbplmlfryajoonyzb.supabase.co`

---

## الخلاصة التنفيذية

| المنصة | الحكم |
|--------|--------|
| **كود Android / Play Internal** | جاهز بنسبة **~88–92%** (حواجز تشغيلية أمنية + minify) |
| **App Store / TestFlight** | **~55%** — يحتاج Mac + شهادة Apple + IPA موقّع |
| **Critical في الشجرة المتتبَّعة** | لا مفاتيح `service_role` / كلمات مرور متتبَّعة |
| **Critical تشغيلي** | مفتاح توقيع Android + كلمات المرور ما زالت في **تاريخ Git العام** |

---

## 1) Hardcoded Secrets / Keys

| الحالة | البند | الدليل |
|--------|------|--------|
| ✅ جاهز 100% (الشجرة) | لا `service_role` / JWT secret / Firebase / `AIza` / private PEM | بحث كامل في `lib/` و`android/` و`.env*` |
| ✅ مقبول بالتصميم | مفتاح Supabase **publishable/anon** في العميل | `lib/sync/supabase_config.dart:20-21` |
| ✅ | `android/signing/` متتبَّع = `README` + `key.properties.example` فقط | — |
| ✅ | `.env` / `key.properties` / keystore في `.gitignore` | — |
| 🔴 **CRITICAL** | Keystore + كلمات مرور في **تاريخ Git** والمستودع عام | commit `b0d541a` → `android/signing/sabora-release.keystore`, `.p12`, `key.properties`, `CREDENTIALS.txt` |
| 🟠 HIGH | نفس كلمات المرور الضعيفة محلياً (غير متتبَّعة) | `android/key.properties` (gitignore): `sabora-release-store` / `sabora-release-key` |

**مفتاح anon ليس سراً** طالما RLS مفعّل. السر الحقيقي = `service_role` + مفتاح التوقيع.

### إجراء فوري (Critical)

1. تأكيد **Play App Signing** وتدوير upload key إن لزم.
2. تنظيف التاريخ (على جهازك / CI محمي):

```bash
git filter-repo \
  --path android/signing/sabora-release.keystore \
  --path android/signing/sabora-upload.p12 \
  --path android/signing/key.properties \
  --path android/signing/CREDENTIALS.txt \
  --invert-paths
# ثم force-push محسوب + تدوير المفتاح
```

3. استبدال كلمات مرور التوقيع بكلمات قوية خارج Git.

---

## 2) حماية API / SSL-TLS

| البند | الحالة | الدليل |
|-------|--------|--------|
| HTTPS فقط للـ API | ✅ 100% | `SupabaseConfig.productionUrl` = `https://…supabase.co` |
| لا localhost/staging في `lib/` | ✅ 100% | بحث `localhost` / `127.0.0.1` / `http://` في Dart = فارغ |
| Android cleartext معطّل | ✅ 100% | `network_security_config.xml` → `cleartextTrafficPermitted="false"` |
| iOS ATS | ✅ 100% | لا `NSAllowsArbitraryLoads` |
| كتابات تتطلب JWT | ✅ | `hasJwtSession` + Secure Storage |
| RLS حي (anon) | ✅ | `docs/rls-live-verification.md` + `scripts/verify_rls_live.sh` |
| Certificate pinning | ⬜ اختياري | غير مطبّق — مقبول لمعظم التطبيقات |

**جاهز 100%** لمتطلبات النقل الآمن الأساسية.

---

## 3) صلاحيات التطبيق (Permissions)

| المنصة | الصلاحيات | الحكم |
|--------|-----------|--------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط | ✅ 100% — لا كاميرا/موقع/جهات اتصال/تخزين |
| Android | `allowBackup="false"` + data extraction rules | ✅ |
| iOS | لا `NSCamera` / `NSLocation` / `NSPhoto` / Contacts | ✅ 100% |
| iOS | `LSApplicationQueriesSchemes`: snapchat/https/http | ✅ لفتح روابط الدعم فقط |

---

## 4) المصادقة والتخزين الآمن محلياً

| البند | الحالة | الدليل |
|-------|--------|--------|
| جلسة JWT في Secure Storage | ✅ 100% | `SecureSessionLocalStorage` → `flutter_secure_storage` (Keychain / Keystore AES-GCM) |
| كلمات المرور لا تُحفظ محلياً | ✅ | تُمرَّر فقط لـ Auth HTTPS |
| `obscureText` + تحقق قوة كلمة المرور | ✅ | validators (≥8 + حرف ورقم) |
| SQLite المجتمع | ⚠️ Medium | plaintext (`sqflite`) — محتوى عام/تعليمي؛ التوكنات ليست فيه |

**جاهز 100%** لمتطلبات المتاجر للتخزين الآمن للجلسة.

---

## 5) طباعة Debug في Release

| البند | الحالة |
|-------|--------|
| لا `print(` في `lib/` | ✅ 100% |
| كل `debugPrint` داخل `kDebugMode` (0 ungated) | ✅ 100% |
| `CrashReporter` لا يطبع في Release | ✅ |

---

## 6) Memory Leaks / أداء الاستعلامات

| البند | الحالة | ملاحظات |
|-------|--------|---------|
| Controllers / Timers / subscriptions تُلغى | ✅ | screens + ConnectivityGate + Realtime mixin |
| حارس `mounted` / `context.mounted` | ✅ | قبل `setState` |
| LIMIT على الاستعلامات | ✅ | feed 50 · discussions 50 · courses 100 · replies 100 |
| مزامنة بصفحات 200 | ✅ | `_pullTable` |
| N+1 في كتّاب المزامنة | ⚠️ Medium | SELECT ثم INSERT لكل صف — مقبول للحجم الحالي |
| لا pagination في UI (load-more) | ⚠️ Medium | قوائم محدودة بـ LIMIT فقط |
| تقدّم الدورات لا يُرفع للسيرفر | 🟠 HIGH | `_pushOwnedContent` يرفع members/posts/discussions/replies فقط |
| الإعجابات محلية فقط | ⚠️ Medium | `likePost` يعدّل SQLite دون push |

### تعديل مقترح — دفع تقدّم الدورات

```dart
// داخل _pushOwnedContent() بعد replies:
final enrollments = await _database.db.query(
  'enrollments',
  where: 'owner_id = ? OR member_id IN (SELECT id FROM members WHERE auth_user_id = ?)',
  whereArgs: [uid, uid],
);
count += await _upsertTable(
  'enrollments',
  enrollments.map((row) => _mapEnrollment(row, uid)).toList(),
);
// بالمثل لـ lesson_progress إن وُجد الجدول + سياسات RLS للكتابة بملكية auth.uid()
```

---

## 7) Error Handling / منع الانهيار

| البند | الحالة | الدليل |
|-------|--------|--------|
| `runZonedGuarded` | ✅ | `lib/main.dart` |
| `FlutterError.onError` + `PlatformDispatcher.onError` | ✅ | → `CrashReporter` |
| شاشة فشل الإقلاع | ✅ | `_StartupErrorApp` |
| try/catch حول Auth / Sync / DB UI | ✅ | snackbars عربية عامة |
| Crashlytics / Sentry في Release | 🟠 HIGH | `CrashReporter` جسم فارغ في Release — أخطاء تُبتلع بدون telemetry |
| Force-unwraps على صفوف DB | ⚠️ Medium | `row['…']! as String` — خطر عند صف تالف |

### تعديل مقترح — Crashlytics

```dart
// lib/utils/crash_reporter.dart
static void recordFlutterError(FlutterErrorDetails details) {
  if (kDebugMode) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
    return;
  }
  FirebaseCrashlytics.instance.recordFlutterFatalError(details);
}

static void recordError(Object error, StackTrace stack, {bool fatal = false}) {
  if (kDebugMode) {
    debugPrint('Error${fatal ? ' (fatal)' : ''}: $error\n$stack');
    return;
  }
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal);
}
```

---

## 8) Offline / عدم الاتصال

| البند | الحالة | الدليل |
|-------|--------|--------|
| `connectivity_plus` + مجس HTTPS حقيقي | ✅ 100% | `ConnectivityService` |
| راية Offline دائمة + snackbars | ✅ | `ConnectivityGate` |
| auto-sync عند العودة | ✅ | `_autoSyncOnReconnect` |
| منع Auth/Sync بدون شبكة | ✅ | profile + auth service |
| قراءة محلية SQLite offline-first | ✅ | — |
| طابور outbox / dirty flags | ⚠️ Medium | الاعتماد على sync لاحق؛ لا UI حالة لكل صف |
| `_online = true` حتى أول فحص | ⚠️ Low | نافذة قصيرة خاطئة عند الإقلاع |

**جاهز ~95%** لتجربة Offline الأساسية.

---

## 9) الشاشات / الاتجاهات / المقاسات

| البند | الحالة |
|-------|--------|
| Portrait مقفل (Android + iOS + iPad) | ✅ مقصود |
| RTL عربي + `locale: ar` | ✅ 100% |
| `Responsive` helpers + tablet NavigationRail ≥600 | ✅ |
| `pagePadding` / ellipsis / TextScaler clamp | ✅ |
| بعض صفوف نص قصيرة بلا `Flexible` | ⚠️ Low | نادر overflow على أسماء طويلة جداً |

**جاهز ~95%** للشاشات العمودية العربية.

---

## 10) الإصدار وملفات الإعداد

| المصدر | القيمة | الحالة |
|--------|--------|--------|
| `pubspec.yaml` | `version: 1.0.5+6` | ✅ 100% |
| Android `versionName` / `versionCode` | من Flutter (`1.0.5` / `6`) | ✅ |
| iOS `CFBundleShortVersionString` / `CFBundleVersion` | `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)` | ✅ |
| Dart obfuscation في سكربتات Release | `--obfuscate --split-debug-info` | ✅ |
| Android R8 / minify / ProGuard | ❌ غير مفعّل | 🟠 HIGH |
| توقيع Release يرفض debug | ✅ fail-closed بدون `key.properties` | |

### تعديل مقترح — minify في Gradle

```kotlin
// android/app/build.gradle.kts — buildTypes.release
release {
    signingConfig = signingConfigs.getByName("release")
    isMinifyEnabled = true
    isShrinkResources = true
    proguardFiles(
        getDefaultProguardFile("proguard-android-optimize.txt"),
        "proguard-rules.pro",
    )
}
```

أضف `android/app/proguard-rules.pro` بقواعد Flutter/Supabase حسب الحاجة، واختبر APK بعد التفعيل.

---

## 11) Staging / Localhost → Production

| البند | الحالة |
|-------|--------|
| لا روابط تطوير في `lib/` | ✅ 100% |
| API الإنتاج موحّد كـ fallback | ✅ `productionUrl` / `productionAnonKey` |
| روابط قانونية عامة تعمل (HTTP 200) | ✅ Telegraph |
| `localhost` فقط في سكربتات preview (dev) | ✅ مقبول |

**روابط المتاجر (الصقها في Console):**

- Privacy: https://telegra.ph/Saboora-Privacy-Policy-08-04  
- Terms: https://telegra.ph/Saboora-Terms-of-Service-08-04  

---

## يحتاج إصلاح فوراً (Critical / High)

| # | الشدة | الموضوع | الإجراء |
|---|--------|---------|---------|
| 1 | 🔴 **CRITICAL** | Keystore + كلمات مرور في تاريخ Git العام (`b0d541a`) | تدوير upload key + Play App Signing + (مفضّل) `git filter-repo` |
| 2 | 🟠 HIGH | لا telemetry للانهيارات في Release | ربط Crashlytics/Sentry في `CrashReporter` |
| 3 | 🟠 HIGH | لا R8/minify في Android release | تفعيل minify + ProGuard + اختبار |
| 4 | 🟠 HIGH | تقدّم الدورات/الدروس لا يُرفع | توسيع `_pushOwnedContent` + سياسات RLS |
| 5 | 🟠 HIGH (تشغيلي iOS) | لا IPA موقّع | بناء على Mac بشهادة Apple |
| 6 | 🟡 MEDIUM | `google_fonts` قد يجلب الخطوط من الشبكة | `GoogleFonts.config.allowRuntimeFetching = false` + تضمين Cairo كـ assets |
| 7 | 🟡 MEDIUM | الإعجابات محلية فقط + لا outbox | مزامنة likes أو توثيق كسلوك مقصود |
| 8 | 🟡 MEDIUM | N+1 في كتّاب المزامنة / لا load-more | تحسين عند نمو البيانات |

---

## جاهز 100%

| المحور | الحكم |
|--------|--------|
| لا أسرار `service_role` / كلمات مرور في الشجرة المتتبَّعة | ✅ |
| HTTPS + منع cleartext + ATS | ✅ |
| صلاحيات الحد الأدنى (Android/iOS) | ✅ |
| JWT في Keychain/Keystore | ✅ |
| كل `debugPrint` تحت `kDebugMode` — لا `print` | ✅ |
| Offline banner + reachability + auto-sync | ✅ |
| RTL عربي + Portrait + responsive أساسي | ✅ |
| الإصدار موحّد `1.0.5+6` · `com.sabora.sabora` | ✅ |
| لا localhost/staging في كود التطبيق | ✅ |
| روابط قانونية عامة تعمل | ✅ |
| RLS سلوكي (anon) موثّق | ✅ |
| توقيع Release fail-closed + Dart obfuscation في السكربتات | ✅ |

---

## نسب الجاهزية التقريبية

| المسار | النسبة | ما يمنع 100% |
|--------|--------|----------------|
| أمان الشجرة الحالية | **95%** | pinning اختياري · SQLite plaintext |
| Google Play Internal | **88–92%** | تاريخ المفتاح · minify · لصق الروابط · Crashlytics |
| App Store | **~55%** | Mac/IPA/شهادة + نفس نقاط Android |
| إطلاق عام مزدوج | **75–80%** | أعلاه + اختبارات داخلية |

---

## تعديلات مقترحة إضافية

### أ) تعطيل جلب google_fonts وقت التشغيل

```dart
// في main() قبل runApp:
GoogleFonts.config.allowRuntimeFetching = false;
```

ثم أضف ملفات Cairo تحت `assets/fonts/` وسجّلها في `pubspec.yaml`.

### ب) مسح كلمة المرور بعد نجاح الدخول

```dart
if (result.success) {
  _passwordController.clear();
}
```

### ج) قراءة آمنة لصفوف DB

```dart
final id = row['id'] as String?;
if (id == null || id.isEmpty) return null; // تخطّي الصف التالف
```

---

## حكم النشر النهائي

| المنصة | الحكم |
|--------|--------|
| **Google Play Internal testing** | ✅ ممكن بعد: مفتاح توقيع آمن (ومدوّر إن لزم) + لصق روابط الخصوصية/الشروط |
| **Google Play Production** | بعد Internal + (مفضّل بشدة) Crashlytics + minify |
| **App Store / TestFlight** | ⬜ يحتاج بيئة Mac + حساب Apple Developer |
| قبل أي إطلاق عام | عالج بند Critical #1 (تاريخ المفتاح في الريبو العام) |
