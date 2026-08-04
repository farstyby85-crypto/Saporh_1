# فحص شامل جاهزية النشر — سبوره / Sabora `1.0.5+6` (بعد الإصلاحات)

**التاريخ:** 2026-08-04  
**الكود المفحوص:** فرع `cursor/audit-fixes-immediate-828d` @ `ea71c58` (PR [#34](https://github.com/farstyby85-crypto/Saporh_1/pull/34) — **لم يُدمج في `main` بعد**)  
**Bundle / applicationId:** `com.sabora.sabora`  
**الإصدار:** `1.0.5+6`  
**المستودع:** **PUBLIC**  
**Supabase:** `https://rpcdbplmlfryajoonyzb.supabase.co`  
**اختبار وقت الفحص:** `flutter test` ✅ (6/6)

> ملاحظة: فحص `origin/main` وحده يظهر فجوات (minify / progress sync / fonts / CrashReporter) لأن #34 لم يُدمج بعد. هذا التقرير يعكس **أحدث كود جاهز للدمج**.

---

## الخلاصة التنفيذية

| المسار | الجاهزية |
|--------|----------|
| كود التطبيق (فرع #34) | **~93–95%** |
| Google Play Internal | **~90–93%** بعد دمج #34 + تطبيق SQL 004 + لصق الروابط |
| App Store / TestFlight | **~55%** — يحتاج Mac + شهادة Apple |
| Critical في الشجرة المتتبَّعة | **لا يوجد** |
| Critical تشغيلي | مفتاح التوقيع في **تاريخ Git** + الريبو عام · SQL 004 على السيرفر الحي |

---

## 1) Hardcoded Secrets / Keys

| الحالة | البند | الدليل |
|--------|------|--------|
| ✅ 100% (الشجرة) | لا `service_role` / private key / Firebase secret متتبَّع | بحث كامل — إشارات تحذيرية فقط |
| ✅ مقبول | مفتاح Supabase **publishable/anon** في العميل | `lib/sync/supabase_config.dart:20-21` |
| ✅ | `android/signing/` = README + example فقط | — |
| ✅ | `.env` / keystore / `key.properties` في gitignore | — |
| 🔴 **CRITICAL** | Keystore + كلمات مرور في **تاريخ Git** العام | blobs من `b0d541a` ما زالت قابلة للاستخراج (`sabora-release.keystore`, `CREDENTIALS.txt`, `key.properties`) |

**إجراء فوري:** اعتبر upload key مخترقاً → Play App Signing + طلب استبدال upload key → (اختياري) `git filter-repo`. انظر `android/signing/README.md`.

---

## 2) حماية API / SSL-TLS

| البند | الحالة | الدليل |
|-------|--------|--------|
| HTTPS للـ API | ✅ 100% | `productionUrl` = `https://…supabase.co` |
| لا localhost/staging في `lib/` | ✅ 100% | بحث فارغ |
| Android cleartext معطّل | ✅ 100% | `network_security_config.xml` |
| iOS ATS | ✅ 100% | لا `NSAllowsArbitraryLoads` |
| مجس الشبكة عبر HTTPS | ✅ | `ConnectivityService` |
| RLS في المستودع | ✅ | `setup_all.sql` + `003` + `004` |
| تطبيق SQL 004 على السيرفر الحي | ⚠️ مطلوب يدوياً | نفّذ `004_user_progress_and_likes.sql` في SQL Editor |
| Certificate pinning | ⬜ اختياري | غير مطبّق |

**جاهز 100%** للنقل الآمن في الكود. تطبيق 004 على الإنتاج متبقٍ.

---

## 3) صلاحيات التطبيق

| المنصة | الصلاحيات | الحكم |
|--------|-----------|--------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط | ✅ 100% |
| Android | `allowBackup="false"` | ✅ |
| iOS | لا Camera/Location/Contacts/Photos | ✅ 100% |
| iOS | `LSApplicationQueriesSchemes` لـ snapchat/https | ✅ للدعم فقط |

---

## 4) المصادقة والتخزين الآمن

| البند | الحالة | الدليل |
|-------|--------|--------|
| JWT في Secure Storage | ✅ 100% | `SecureSessionLocalStorage` → Keychain/Keystore |
| كلمات المرور لا تُحفظ | ✅ | تُمرَّر لـ Auth HTTPS فقط |
| مسح كلمة المرور بعد النجاح | ✅ | `profile_screen.dart` → `_passwordController.clear()` |
| SQLite المجتمع plaintext | ⚠️ Medium مقبول | محتوى تعليمي عام؛ التوكنات ليست فيه |
| جداول تقدّم/إعجابات مملوكة | ✅ في الكود | `user_course_progress` / `user_lesson_progress` / `post_likes` |

**جاهز 100%** لمتطلبات المتاجر للجلسة الآمنة.

---

## 5) طباعة Debug في Release

| البند | الحالة |
|-------|--------|
| لا `print(` في `lib/` | ✅ 100% |
| كل `debugPrint` تحت `kDebugMode` (0 ungated) | ✅ 100% |
| CrashReporter Release لا يطبع أسراراً | ✅ — يكتب ملفاً منقّحاً محلياً |

---

## 6) Memory Leaks / أداء الاستعلامات

| البند | الحالة |
|-------|--------|
| Controllers/Timers/subscriptions تُلغى | ✅ |
| حارس `mounted` | ✅ |
| LIMIT على القوائم | ✅ |
| مزامنة بصفحات 200 + transaction | ✅ |
| دفع تقدّم الدورات/الدروس/الإعجابات | ✅ (في #34) |
| N+1 SELECT-then-write في بعض الكتّاب | ⚠️ Medium | مقبول للحجم الحالي |
| لا infinite scroll في UI | ⚠️ Medium | حدود LIMIT كافية للإطلاق الأول |

---

## 7) Error Handling

| البند | الحالة | الدليل |
|-------|--------|--------|
| `runZonedGuarded` + معالجات عامة | ✅ | `main.dart` |
| شاشة فشل الإقلاع | ✅ | — |
| try/catch حول Auth/Sync/UI | ✅ | snackbars عربية |
| CrashReporter Release | ✅ محسّن | ملف محلي منقّح `sabora_crash_log.jsonl` |
| Crashlytics/Sentry سحابي | ⚠️ Should | جاهز للربط عبر `SENTRY_DSN` / Firebase لاحقاً |

---

## 8) Offline

| البند | الحالة |
|-------|--------|
| `_online = false` حتى أول فحص | ✅ |
| راية offline + snackbars | ✅ |
| auto-sync عند العودة | ✅ |
| منع Auth بدون شبكة | ✅ |
| SQLite offline-first | ✅ |
| مجس HTTPS حقيقي | ✅ |

**جاهز ~98%**.

---

## 9) الشاشات / الاتجاهات / المقاسات

| البند | الحالة |
|-------|--------|
| Portrait مقفل | ✅ مقصود |
| RTL عربي | ✅ 100% |
| Tablet NavigationRail ≥600 | ✅ |
| `pagePadding` + TextScaler clamp | ✅ |
| خطوط Cairo مضمّنة (لا جلب شبكة) | ✅ |

**جاهز ~97%**.

---

## 10) الإصدار وملفات الإعداد

| المصدر | القيمة | الحالة |
|--------|--------|--------|
| `pubspec.yaml` | `1.0.5+6` | ✅ 100% |
| Android versionName/Code | من Flutter | ✅ |
| iOS FLUTTER_BUILD_* | ✅ | ✅ |
| R8 minify + shrinkResources | ✅ | `build.gradle.kts` |
| ProGuard rules | ✅ | `proguard-rules.pro` |
| Dart `--obfuscate` في السكربتات | ✅ | — |
| بناء Release موثّق | ✅ | AAB/APK نجحا مع R8 |

---

## 11) Staging → Production + الروابط القانونية

| البند | الحالة |
|-------|--------|
| لا localhost في `lib/` | ✅ 100% |
| API الإنتاج موحّد | ✅ |
| Privacy/Terms (Telegraph) | ✅ HTTP 200 |
| jsDelivr (الريبو عام) | متاح كمرآة |

**الصق في المتاجر:**

- https://telegra.ph/Saboora-Privacy-Policy-08-04  
- https://telegra.ph/Saboora-Terms-of-Service-08-04  

---

## يحتاج إصلاح / إجراء فوراً

| # | الشدة | الموضوع | الإجراء |
|---|--------|---------|---------|
| 1 | 🔴 **CRITICAL** | مفتاح التوقيع في تاريخ Git + ريبو **عام** | تدوير upload key + Play App Signing · اختياري filter-repo |
| 2 | 🟠 HIGH | PR #34 غير مدمج في `main` | ادمج #34 قبل بناء المتجر من main |
| 3 | 🟠 HIGH | SQL 004 غير مؤكد على السيرفر الحي | نفّذ `004_user_progress_and_likes.sql` في Supabase SQL Editor |
| 4 | 🟠 HIGH (تشغيلي) | لا IPA موقّع | بناء على Mac + Apple Developer |
| 5 | 🟡 MEDIUM | لا Crashlytics/Sentry سحابي بعد | اربط عند جاهزية الحساب |
| 6 | 🟡 MEDIUM | N+1 في كتّاب المزامنة / لا load-more | تحسين عند نمو البيانات |
| 7 | 🟡 MEDIUM | Certificate pinning اختياري | غير مطلوب للإطلاق الأول |
| 8 | 🟢 LOW | `android:supportsRtl="true"` صراحة | تحسين توثيقي (RTL مفروض من Flutter) |

---

## جاهز 100%

| المحور | الحكم |
|--------|--------|
| لا أسرار في الشجرة المتتبَّعة | ✅ |
| HTTPS + منع cleartext + ATS | ✅ |
| صلاحيات الحد الأدنى | ✅ |
| JWT في Keychain/Keystore + مسح كلمة المرور | ✅ |
| `debugPrint` gated — لا `print` | ✅ |
| Offline fail-closed + auto-sync | ✅ |
| RTL + Portrait + responsive أساسي + Cairo offline | ✅ |
| الإصدار `1.0.5+6` · `com.sabora.sabora` | ✅ |
| لا localhost/staging في كود التطبيق | ✅ |
| روابط قانونية عامة تعمل | ✅ |
| R8 minify + Dart obfuscation | ✅ |
| مزامنة تقدّم/إعجابات في الكود (#34) | ✅ |
| معالجة أخطاء عامة + سجل أعطال محلي | ✅ |

---

## تعديلات مقترحة متبقية

### أ) دمج #34 ثم تطبيق SQL

```sql
-- في Supabase SQL Editor:
-- الصق محتوى supabase/migrations/004_user_progress_and_likes.sql
```

### ب) ربط Sentry (اختياري)

```dart
// عند توفر REST DSN:
// --dart-define=SENTRY_DSN=https://...@...
// ثم فعّل Sentry.captureException داخل CrashReporter.recordError
```

### ج) supportsRtl صراحة (Low)

```xml
<!-- AndroidManifest <application> -->
android:supportsRtl="true"
```

### د) تدوير المفتاح (Critical تشغيلي)

راجع خطوات `android/signing/README.md` — لا ترفع keystore جديداً إلى Git أبداً.

---

## نسب الجاهزية

| المسار | النسبة | ما يمنع 100% |
|--------|--------|----------------|
| أمان الشجرة (#34) | **96%** | pinning اختياري · SQLite plaintext |
| Google Play Internal | **90–93%** | دمج #34 · SQL 004 · تدوير المفتاح · لصق الروابط |
| App Store | **~55%** | Mac/IPA/شهادة |
| إطلاق عام مزدوج | **~80–85%** | أعلاه + اختبارات داخلية + Crashlytics مفضّل |

---

## حكم النشر النهائي

| المنصة | الحكم |
|--------|--------|
| **Google Play Internal** | ✅ بعد: دمج #34 + تطبيق SQL 004 + مفتاح توقيع آمن/مدوّر + لصق Privacy/Terms |
| **Google Play Production** | بعد Internal ناجح + (مفضّل) Crashlytics |
| **App Store / TestFlight** | ⬜ يحتاج بيئة Mac |
| **قبل أي إطلاق عام** | عالج Critical #1 (تاريخ المفتاح) |
