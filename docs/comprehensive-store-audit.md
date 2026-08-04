# فحص شامل جاهزية المتاجر والأمان — سبوره 1.0.5+6

**التاريخ:** 2026-08-04 (إعادة فحص بعد جولة الإصلاحات + التحسينات الهندسية)  
**الفرع المفحوص:** `cursor/audit-fixes-round2-828d`  
**التطبيق:** سبوره / Sabora · `com.sabora.sabora` · `1.0.5+6`  
**المستودع:** Private  
**PR الإصلاحات:** [#29](https://github.com/farstyby85-crypto/Saporh_1/pull/29) (يجب دمجه في `main`)  
**مراجع:** `docs/audit-fixes-round2.md` · `docs/engineering-improvements.md`

---

## الخلاصة التنفيذية

| الحكم | التفاصيل |
|--------|-----------|
| كود التطبيق (بعد #29) | **جاهز بنسبة عالية جداً** للمتاجر من ناحية الأمان/الصلاحيات/التخزين/Offline/الإصدار |
| حواجز متبقية | **تشغيلية:** دمج #29 · تنظيف تاريخ Git من المفتاح · التحقق من RLS على مشروع Supabase الحي · IPA على Mac · لصق روابط الخصوصية في Console |
| `main` بدون دمج #29 | ما زال يحتوي ملفات توقيع Android الحساسة → **Critical على main حتى الدمج** |

---

## 1) المفاتيح والأسرار (Hardcoded Secrets)

| الحالة | النتيجة |
|--------|---------|
| ✅ جاهز على فرع الإصلاحات | لا keystore/كلمات مرور في الشجرة المتتبَّعة |
| ⚠️ High | الأسرار ما زالت في **تاريخ Git** (`b0d541a`) وفي `main` حتى يُدمج #29 |

### ما هو موجود الآن (فرع الإصلاحات)

| عنصر | الحكم |
|------|--------|
| `android/signing/` | `README.md` + `key.properties.example` فقط (placeholders) |
| `service_role` / JWT secrets / Firebase / Google client secret | غير موجود |
| مفتاح Supabase publishable/anon في `supabase_config.dart` | ✅ مقبول بالتصميم (عميل + RLS) |

### Critical على `main` قبل دمج #29

| ملف على `main` | المشكلة |
|----------------|---------|
| `android/signing/sabora-release.keystore` / `.p12` | مفتاح خاص |
| `android/signing/key.properties` / `CREDENTIALS.txt` | كلمات مرور ضعيفة نصاً |

**الإجراء الفوري:**
1. ادمج [#29](https://github.com/farstyby85-crypto/Saporh_1/pull/29)
2. إن رُفع المفتاح لأي مكان غير موثوق: دوّر مفتاح Play / فعّل Play App Signing
3. اختياري قوي: `git filter-repo` لإزالة الملفات من التاريخ

---

## 2) حماية الـ API و SSL/TLS

| البند | الحالة | الدليل |
|-------|--------|--------|
| HTTPS للـ API | ✅ | `https://rpcdbplmlfryajoonyzb.supabase.co` |
| Android cleartext معطّل | ✅ | `network_security_config.xml` |
| iOS ATS افتراضي | ✅ | لا `NSAllowsArbitraryLoads` |
| لا HttpOverrides / ثقة عمياء | ✅ | — |
| كتابات تتطلب JWT | ✅ | `hasJwtSession` + Secure Storage |
| RLS في المستودع | ✅ | `setup_all.sql` + `003` بملكية `auth.uid()` |
| `001` بدون سياسات مفتوحة | ✅ بعد الإصلاح | يسقط السياسات القديمة فقط |
| `002` بدون كتابة عامة | ✅ بعد الإصلاح | SELECT فقط ثم `003` للكتابة |
| Certificate pinning | ⬜ اختياري | غير مطلوب لمعظم التطبيقات |

### High — تشغيلي

| ID | المشكلة | الإجراء |
|----|---------|---------|
| H1 | لا يمكن التأكد من سياسات المشروع الحي من Git | أعد تشغيل `supabase/setup_all.sql` على المشروع إن لم تكن متأكداً |

### Medium — تصميم

| ID | المشكلة | اقتراح |
|----|---------|--------|
| M1 | ادعاء ملكية posts/discussions عبر `author_id` المحلي للبذرة (`u0`) | بعد أول تسجيل، أنشئ عضواً بـ `auth.uid()` كـ id أو أعد ربط المؤلف |
| M2 | `members` SELECT عام قد يكشف `auth_user_id` | View بدون العمود (اختياري) |

---

## 3) صلاحيات التطبيق

| المنصة | الصلاحيات | الحكم |
|--------|-----------|--------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط | ✅ جاهز 100% |
| iOS | لا Camera/Location/Contacts/Photos | ✅ جاهز 100% |
| `allowBackup="false"` | ✅ | — |

لا صلاحيات غير ضرورية.

---

## 4) المصادقة والتخزين الآمن

| البند | الحالة | الملف |
|-------|--------|-------|
| JWT في Secure Storage | ✅ | `secure_session_storage.dart` (Keychain / Keystore) |
| كلمة المرور لا تُحفظ محلياً | ✅ | — |
| تحقق ≥8 + حرف ورقم | ✅ | `validators.dart` |
| SQLite المجتمع | ⚠️ اختياري | بيانات غير شديدة الحساسية — SQLCipher لاحقاً إن لزم |

**جاهز 100%** لمتطلبات المتاجر الأساسية.

---

## 5) الطباعة في Release

| البند | الحالة |
|-------|--------|
| لا `print(` في `lib/` | ✅ |
| كل `debugPrint` تحت `kDebugMode` | ✅ |
| `FlutterError.presentError` في Debug فقط | ✅ بعد الإصلاح |

---

## 6) الذاكرة والاستعلامات

| البند | الحالة |
|-------|--------|
| LIMIT على feed/discussions/courses/replies | ✅ بعد الإصلاح |
| حارس `mounted` في Home | ✅ بعد الإصلاح |
| Controllers/subscriptions تُلغى | ✅ |
| سحب المزامنة داخل transaction + صفحات 200 | ✅ محسّن |
| `getEnrolledCourses` / دروس بلا حد صارم | ⚠️ Low — حجم كتالوج صغير حالياً |

---

## 7) معالجة الأخطاء

| البند | الحالة |
|-------|--------|
| `runZonedGuarded` + معالجات عامة | ✅ `main.dart` |
| شاشة فشل الإقلاع | ✅ |
| رسائل Auth عامة (بدون نص سيرفر خام) | ✅ بعد الإصلاح |
| Crashlytics / Sentry | ❌ Should-fix قبل النطاق الواسع |

---

## 8) Offline

| البند | الحالة |
|-------|--------|
| راية Offline + SnackBars | ✅ |
| منع Auth/Sync بدون شبكة | ✅ |
| auto-sync عند العودة | ✅ |
| SQLite محلي | ✅ |
| فحص reachability حقيقي | ⚠️ Medium — يعتمد `connectivity_plus` |
| مزامنة تقدّم الدورات للسحابة | ⚠️ غير مفعّل (محلي) |

**جاهز للمتاجر** مع فجوات تحسين معروفة.

---

## 9) الشاشات والاتجاهات

| البند | الحالة |
|-------|--------|
| Portrait مقفل (هاتف + iPad) | ✅ مقصود |
| Tablet rail ≥600 | ✅ |
| `pagePadding` في Home/Courses/Discussions | ✅ بعد الإصلاح |
| ellipsis / Flexible للوسوم | ✅ بعد الإصلاح |
| شاشات detail/profile ما زال بعضها `EdgeInsets(20)` | ⚠️ Low |

---

## 10) الإصدار

| المصدر | القيمة | الحالة |
|--------|--------|--------|
| `pubspec.yaml` | `1.0.5+6` | ✅ |
| Android versionName/Code | `1.0.5` / `6` | ✅ |
| iOS عبر Flutter | `FLUTTER_BUILD_NAME/NUMBER` | ✅ |
| Bundle / applicationId | `com.sabora.sabora` | ✅ متطابق |
| RunnerTests | `1.0.4` | ⚠️ Low — هدف اختبار فقط |

---

## 11) الإنتاج vs التطوير

| البند | الحالة |
|-------|--------|
| لا localhost / 10.0.2.2 / staging في Dart | ✅ |
| API الإنتاج موحّد | ✅ |
| روابط قانونية عامة (Telegraph) | ✅ HTTP 200 |
| jsDelivr | كاش قديم محتمل — **لا تعتمد عليه** والمستودع Private |

روابط المتجر الحالية:

- Privacy: https://telegra.ph/Saboora-Privacy-Policy-08-04  
- Terms: https://telegra.ph/Saboora-Terms-of-Service-08-04  

---

## يحتاج إصلاح فوراً (Critical / High)

| # | الشدة | الموضوع | أين | الإجراء |
|---|--------|---------|-----|---------|
| 1 | **Critical** على `main` | مفتاح Android في Git | `main` قبل #29 | **ادمج #29 فوراً** |
| 2 | **High** | أسرار التوقيع في تاريخ Git | history | دوّر المفتاح / filter-repo إن لزم |
| 3 | **High** | التحقق من RLS الحي | Supabase | شغّل `setup_all.sql` |
| 4 | **High** تشغيلي | لا IPA موقّع | iOS | Mac + Apple cert |
| 5 | **Medium** | لصق روابط الخصوصية في Console | Play/App Store | الصق روابط Telegraph |
| 6 | **Should** | Crash reporting | الكود | Sentry/Crashlytics |

---

## جاهز 100% (بعد دمج #29)

| المحور | جاهز |
|--------|------|
| لا أسرار خادم / لا keystore في الشجرة الحالية | ✅ |
| HTTPS + منع cleartext + ATS | ✅ |
| صلاحيات الحد الأدنى | ✅ |
| JWT في Secure Storage | ✅ |
| `debugPrint` آمن في Release | ✅ |
| Offline banner + auto-sync | ✅ |
| LIMIT + mounted + تعقيم Auth + UI أساسي | ✅ |
| الإصدار `1.0.5+6` متسق | ✅ |
| لا localhost/staging | ✅ |
| روابط قانونية عامة تعمل | ✅ |
| سياسات SQL التجريبية مُزالَة من المسار الآمن | ✅ |

---

## تعديلات مقترحة متبقية (اختيارية)

### أ) حد لدروس الدورة المسجّلة

```dart
Future<List<Course>> getEnrolledCourses({int limit = 50}) async {
  final rows = await _database.db.query(
    'courses',
    where: 'progress > ?',
    whereArgs: [0],
    orderBy: 'progress DESC',
    limit: limit,
  );
  return rows.map(_courseFromMap).toList();
}
```

### ب) Crash reporting في `main.dart`

```dart
FlutterError.onError = (details) {
  if (kDebugMode) {
    FlutterError.presentError(details);
  } else {
    // FirebaseCrashlytics.instance.recordFlutterFatalError(details);
  }
};
```

### ج) تنظيف تاريخ المفتاح (على جهازك)

```bash
# بعد دمج #29 — إن احتجت محو التاريخ بالكامل:
git filter-repo --path android/signing/sabora-release.keystore --invert-paths
# ثم دوّر كلمات المرور / المفتاح
```

---

## حكم النشر النهائي

| المنصة | الحكم |
|--------|--------|
| **Google Play Internal** | جاهز بعد: دمج #29 + مفتاح محلي/Play App Signing + لصق روابط Telegraph |
| **App Store / TestFlight** | يحتاج Mac + شهادة Apple Distribution |
| **Production عام** | بعد Internal/TestFlight ناجح + التحقق من RLS الحي + (مفضّل) Crash reporting |

**مرجع إصلاحات الجولة 2:** `docs/audit-fixes-round2.md`
