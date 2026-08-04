# فحص شامل جاهزية المتاجر والأمان — سبوره 1.0.5+6

**التاريخ:** 2026-08-04  
**التطبيق:** سبوره / Sabora · `com.sabora.sabora` · `pubspec.yaml` = `1.0.5+6`  
**المستودع:** `farstyby85-crypto/Saporh_1` (حالياً **Private**)  
**النطاق:** الكود + إعدادات Android/iOS + Supabase SQL + التوقيع + الروابط القانونية

---

## الخلاصة التنفيذية

| الحكم | التفاصيل |
|--------|-----------|
| جاهزية الكود للمتاجر | **عالية** — معظم محاور الأمان والشبكة والصلاحيات والتخزين Offline جاهزة |
| حواجز الإطلاق الفورية | **Critical:** مفتاح توقيع Android + كلمات مروره داخل Git · **High:** روابط الخصوصية/الشروط تعتمد على jsDelivr بينما المستودع Private (قد تنكسر بعد انتهاء الكاش) · لا يوجد IPA موقّع بعد |
| هل يصلح للرفع التجريبي؟ | Android AAB نعم بعد تأمين المفتاح · iOS يحتاج Mac + شهادة Apple |

---

## 1) المفاتيح والأسرار المدمجة (Hardcoded Secrets)

| الحالة | النتيجة |
|--------|---------|
| ❌ Critical | يحتاج إصلاح فوري |
| ✅ جاهز | لا يوجد `service_role` / Firebase / Google client secret / JWT signing secret في `lib/` |

### Critical — يحتاج إصلاح فوراً

**C1. مفتاح توقيع Android + كلمات المرور في Git**

| ملف | المحتوى |
|-----|---------|
| `android/signing/sabora-release.keystore` | مفتاح خاص |
| `android/signing/sabora-release.p12` | مفتاح خاص |
| `android/signing/key.properties` | `storePassword=sabora-release-store` · `keyPassword=sabora-release-key` |
| `android/signing/CREDENTIALS.txt` | نفس كلمات المرور نصاً صريحاً |

رغم أن المستودع **Private** الآن، أي تسريب/متعاون = السيطرة على هوية تحديث Play. كلمات المرور ضعيفة وواضحة.

**الإصلاح المقترح:**
1. احذف الملفات الحساسة من Git (وأعد كتابة التاريخ إن رُفعت للمتجر بهذا المفتاح أو كان المستودع عاماً فترة).
2. خزّن المفتاح في مكان سري (Password manager / Play App Signing).
3. أزل استثناءات `.gitignore` التي تفرض تتبع `android/signing/**`.
4. إن رُفع AAB بهذا المفتاح سابقاً: فعّل Play App Signing و/أو دوّر المفتاح حسب سياسة Google.

### Info — مقبول بالتصميم

**I1. مفتاح Supabase publishable/anon** في `lib/sync/supabase_config.dart` و`.env.example`  
→ آمن للعميل؛ الحماية الحقيقية عبر RLS + JWT.

---

## 2) حماية الـ API والتشفير أثناء النقل (SSL/TLS)

| البند | الحالة | الدليل |
|-------|--------|--------|
| HTTPS فقط للـ API | ✅ | `https://rpcdbplmlfryajoonyzb.supabase.co` |
| Android cleartext معطّل | ✅ | `network_security_config.xml` → `cleartextTrafficPermitted="false"` |
| iOS ATS افتراضي | ✅ | لا `NSAllowsArbitraryLoads` في `Info.plist` |
| لا HttpOverrides / badCertificate | ✅ | لا يوجد في `lib/` |
| Certificate pinning | ⬜ اختياري | غير موجود — مقبول لمعظم تطبيقات المستهلك |
| حماية الكتابة | ✅ | يتطلب JWT (`hasJwtSession`) + سياسات RLS في `setup_all.sql` |

### High — مخاطر تشغيلية (SQL)

| ID | المشكلة | الملف |
|----|---------|-------|
| H1 | سياسات تجريبية `FOR ALL USING (true)` إن شُغّل الملف وحده | `supabase/migrations/001_sabora_schema.sql` |
| H2 | `002_production_rls.sql` يعطي أي مستخدم مصادق كتابة عامة بدون ملكية | يُستبدل بـ `003` / `setup_all.sql` |

**الإصلاح:** اعتمد **فقط** `supabase/setup_all.sql` في الإنتاج، أو احذف السياسات المفتوحة من `001`/`002`.

### Medium — تصميم

| ID | المشكلة | اقتراح |
|----|---------|--------|
| M1 | `members` SELECT عام يكشف `auth_user_id` | View بدون العمود أو تقييد الأعمدة |
| M2 | ربط الردود بالملكية عبر تطابق اسم العرض | اربط دائماً بـ `auth.uid()` فقط |

---

## 3) صلاحيات التطبيق (Permissions)

| المنصة | الصلاحيات | الحكم |
|--------|-----------|--------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط | ✅ جاهز 100% |
| iOS | لا Camera/Location/Contacts/Photo Library usage | ✅ جاهز 100% |
| إضافات | لا صلاحيات حساسة زائدة من plugins | ✅ |

`allowBackup="false"` مضبوط. لا صلاحيات غير ضرورية.

---

## 4) المصادقة والتخزين الآمن محلياً

| البند | الحالة | الملف |
|-------|--------|-------|
| جلسة JWT في Secure Storage | ✅ | `lib/sync/secure_session_storage.dart` (Keychain / Keystore AES-GCM) |
| كلمات المرور لا تُحفظ محلياً | ✅ | تُرسل لـ Supabase Auth فقط |
| قواعد كلمة المرور ≥8 + حرف ورقم | ✅ | `lib/utils/validators.dart` |
| SQLite المجتمع | ⚠️ Medium اختياري | بيانات مجتمع غير شديدة الحساسية — SQLCipher لاحقاً إن لزم |
| SharedPreferences للتوكن | ✅ غير مستخدم للجلسة | — |

**جاهز 100%** لمتطلبات المتاجر الأساسية في هذا المحور.

---

## 5) طباعة Debug في Release (`print` / `debugPrint`)

| البند | الحالة |
|-------|--------|
| لا `print(` عاري في `lib/` | ✅ |
| كل `debugPrint` خلف `kDebugMode` | ✅ |
| `FlutterError.presentError` يعمل دائماً | ⚠️ Low — قد يكتب لـ logcat في Release |

**اقتراح تحسين (اختياري):**

```dart
FlutterError.onError = (details) {
  if (kDebugMode) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  }
  // TODO: أرسل لـ Crashlytics/Sentry في Release
};
```

---

## 6) تسريب ذاكرة / استعلامات غير محسّنة

| الشدة | المشكلة | الموقع |
|-------|---------|--------|
| Medium | استعلامات بلا `LIMIT` (feed/discussions/courses/replies) | `community_repository.dart` |
| Medium | مزامنة صف-بصف (N+1 awaits) | `supabase_sync_service.dart` `_pullTable` |
| Medium | احتمال `setState` بعد dispose في Home like | `home_screen.dart` `_refresh()` بلا فحص `mounted` |
| Low | Realtime soft-pull يعيد تحميل جداول كاملة (debounce 900ms) | مقبول الآن؛ حسّن عند النمو |
| ✅ | Controllers/Subscriptions تُلغى في معظم الشاشات | Ready |

**اقتراح إصلاح `mounted`:**

```dart
Future<void> _refresh() async {
  if (!mounted) return;
  setState(() => _future = _load());
}
```

**اقتراح pagination:**

```sql
SELECT * FROM posts ORDER BY created_at DESC LIMIT 50;
```

---

## 7) معالجة الأخطاء ومنع الانهيار

| البند | الحالة |
|-------|--------|
| `runZonedGuarded` + `FlutterError.onError` + `PlatformDispatcher.onError` | ✅ `main.dart` |
| شاشة خطأ عند فشل الإقلاع | ✅ `_StartupErrorApp` |
| SnackBars عربية لمسارات Auth/Sync | ✅ |
| catch فارغ فقط على dotenv fallback | ✅ آمن |
| Crashlytics / Sentry | ❌ غير موجود — **Should-fix** قبل النطاق الواسع |

**Medium:** رسالة المصادقة قد تعرض نص السيرفر الخام:

```dart
// supabase_auth_service.dart — تجنّب:
return 'خطأ في المصادقة: $message';
// استبدل برسالة عامة ثابتة للمستخدم
```

---

## 8) حالة عدم الاتصال (Offline)

| البند | الحالة |
|-------|--------|
| راية/تنبيه Offline | ✅ `connectivity_gate.dart` |
| منع Auth/Sync بدون شبكة | ✅ |
| مزامنة تلقائية عند العودة | ✅ |
| مجتمع محلي SQLite يعمل Offline | ✅ |
| فحص رابط حقيقي (reachability) لا مجرد الواجهة | ⚠️ Medium — `connectivity_plus` فقط |
| مزامنة تقدّم الدورات للسحابة | ⚠️ غير مفعّل (محلي + دمج عند السحب) |

**جاهز للمتاجر** مع فجوات تحسين معروفة.

---

## 9) توافق الشاشات والاتجاهات

| البند | الحالة |
|-------|--------|
| قفل Portrait (هاتف + iPad) | ✅ مقصود منتجياً |
| Tablet rail عند ≥600px | ✅ `responsive.dart` / `shell_screen.dart` |
| clamp لحجم النص 0.9–1.25 | ✅ |
| `pagePadding()` معرف لكن غير مستخدم في أغلب الشاشات | ⚠️ Medium |
| صفوف tags/author قد تفيض بنصوص طويلة | ⚠️ Medium — أضف `Flexible`/`ellipsis` |

---

## 10) الإصدار في ملفات الإعداد

| المصدر | القيمة | الحالة |
|--------|--------|--------|
| `pubspec.yaml` | `1.0.5+6` | ✅ |
| Android `versionName` / `versionCode` | من Flutter → `1.0.5` / `6` | ✅ |
| iOS `CFBundleShortVersionString` / `CFBundleVersion` | `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)` | ✅ |
| `applicationId` / Bundle ID | `com.sabora.sabora` | ✅ متطابق |
| RunnerTests `MARKETING_VERSION` | `1.0.4` | ⚠️ Low — هدف اختبار فقط |

---

## 11) روابط الإنتاج vs التطوير

| البند | الحالة |
|-------|--------|
| لا `localhost` / `127.0.0.1` / `10.0.2.2` في Dart | ✅ |
| API الإنتاج موحّد | ✅ `rpcdbplmlfryajoonyzb.supabase.co` |
| روابط قانونية افتراضية | jsDelivr على `@main` |

### High — بسبب Private repo

| الرابط | نتيجة الفحص الآن |
|--------|-------------------|
| jsDelivr privacy/terms | 200 (غالباً كاش CDN) |
| `raw.githubusercontent.com/.../privacy` | **404** (المستودع Private) |
| GitHub Pages | **404** |

**خطر:** عند انتهاء كاش jsDelivr ستفشل روابط المتجر. انشر الصفحات على استضافة عامة دائمة (Telegraph/Netlify/مستودع قانوني عام) أو أبقِ المستودع عاماً لملفات `privacy/` و`terms/` فقط.

---

## قائمة Critical / High — أصلح فوراً

| # | الشدة | الموضوع | الإجراء |
|---|--------|---------|---------|
| 1 | **Critical** | مفتاح Android + كلمات المرور في `android/signing/` | احذف من Git · خزّن سراً · دوّر إن لزم |
| 2 | **High** | روابط Privacy/Terms مع مستودع Private | استضافة عامة دائمة غير معتمدة على كاش |
| 3 | **High** | سياسات SQL التجريبية في `001`/`002` | لا تشغّل إلا `setup_all.sql` |
| 4 | **High (تشغيلي)** | لا IPA موقّع بعد | Mac + Apple Distribution cert |
| 5 | **Medium** | `HomeScreen._refresh` بدون `mounted` | أضف الحارس |
| 6 | **Medium** | استعلامات بلا حد + مزامنة صفية | LIMIT/pagination + batch |
| 7 | **Medium** | رسائل Auth الخام في UI | رسائل عامة ثابتة |
| 8 | **Should** | لا Crash reporting | أضف Sentry/Crashlytics |

---

## النقاط المكتملة وجاهزة 100%

| المحور | جاهز |
|--------|------|
| لا `service_role` أو أسرار خادم في العميل | ✅ |
| HTTPS + منع cleartext Android + ATS iOS | ✅ |
| صلاحيات الحد الأدنى فقط | ✅ |
| JWT في Secure Storage (Keychain/Keystore) | ✅ |
| كلمات المرور لا تُخزَّن محلياً + تحقق قوة | ✅ |
| `debugPrint` محمي بـ `kDebugMode` | ✅ |
| معالجات أخطاء عامة تمنع الانهيار الصامت | ✅ |
| Offline banner + منع عمليات الشبكة + auto-sync | ✅ |
| Portrait + تخطيط tablet أساسي | ✅ |
| الإصدار `1.0.5+6` متسق Android/iOS | ✅ |
| لا روابط localhost/staging في كود التطبيق | ✅ |
| هوية الحزمة `com.sabora.sabora` موحّدة | ✅ |

---

## تعديلات مقترحة سريعة (نسخ جاهز)

### أ) حارس `mounted` — `lib/screens/home_screen.dart`

```dart
Future<void> _refresh() async {
  if (!mounted) return;
  setState(() => _future = _load());
}
```

### ب) تعقيم خطأ المصادقة — `lib/sync/supabase_auth_service.dart`

```dart
String _mapAuthError(Object error) {
  // ... مطابقات معروفة ...
  return 'تعذر إتمام المصادقة. تحقق من البيانات أو حاول لاحقاً.';
}
```

### ج) حد استعلام المنشورات — `community_repository.dart`

```dart
Future<List<Post>> fetchPosts({int limit = 50}) async {
  final rows = await db.rawQuery(
    'SELECT * FROM posts ORDER BY created_at DESC LIMIT ?',
    [limit],
  );
  // ...
}
```

---

## حكم النشر النهائي

| المنصة | الحكم |
|--------|--------|
| **Google Play (Internal testing)** | ممكن بعد: تأمين/تدوير مفتاح التوقيع + لصق روابط خصوصية عامة مضمونة |
| **App Store / TestFlight** | غير جاهز حتى بناء IPA على Mac بشهادة Apple |
| **Production عام** | بعد Internal/TestFlight ناجح + Crash reporting مُفضّل + التحقق أن RLS = `setup_all.sql` فقط |

**تفاصيل إضافية لمحاور الصلاحيات/التخزين/Offline/الأخطاء:**  
`docs/store-readiness-permissions-auth-offline-errors.md`
