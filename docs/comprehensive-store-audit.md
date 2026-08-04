# فحص شامل جاهزية المتاجر والأمان — سبوره 1.0.5+6

> **أحدث فحص كامل (11 محوراً):** [`docs/comprehensive-store-audit-2026-08-04.md`](./comprehensive-store-audit-2026-08-04.md)

**التاريخ:** 2026-08-04 (فحص بعد دمج #29؛ محدّث بعد #31/#32)  
**الفرع المفحوص:** `main`  
**التطبيق:** سبوره / Sabora · Bundle ID `com.sabora.sabora` · `1.0.5+6`  
**المستودع:** **Public** حالياً  
**مراجع:** `docs/comprehensive-store-audit-2026-08-04.md` · `docs/audit-fixes-round2.md` · `docs/engineering-improvements.md`

---

## الخلاصة التنفيذية

| الحكم | التفاصيل |
|--------|-----------|
| كود التطبيق على `main` | **جاهز بنسبة عالية جداً** للمتاجر (أمان / صلاحيات / تخزين / Offline / إصدار) |
| Critical في الشجرة الحالية | **لا يوجد** |
| حواجز متبقية | **تشغيلية:** أسرار التوقيع في *تاريخ* Git (والريبو عام) · IPA على Mac · لصق روابط الخصوصية في Console · Crashlytics اختياري |

---

## 1) المفاتيح والأسرار (Hardcoded Secrets)

| الحالة | النتيجة |
|--------|---------|
| ✅ جاهز في الشجرة | لا keystore / كلمات مرور / `service_role` متتبَّعة |
| ⚠️ High | الأسرار ما زالت في **تاريخ Git** (`b0d541a`) — والمستودع **Public** |

### ما في الشجرة الآن

| عنصر | الحكم |
|------|--------|
| `android/signing/` | `README.md` + `key.properties.example` فقط |
| `service_role` / JWT secrets / Firebase / Google client secret | غير موجود |
| مفتاح Supabase publishable/anon | ✅ مقبول بالتصميم (عميل + RLS) |

### High — تاريخ Git

إن كان المفتاح استُخدم أو اطّلع عليه أحد: دوّر مفتاح Play / فعّل Play App Signing، واختياريًا نظّف التاريخ بـ `git filter-repo`.

---

## 2) حماية الـ API و SSL/TLS

| البند | الحالة | الدليل |
|-------|--------|--------|
| HTTPS للـ API | ✅ | `https://rpcdbplmlfryajoonyzb.supabase.co` |
| Android cleartext معطّل | ✅ | `network_security_config.xml` |
| iOS ATS افتراضي | ✅ | لا `NSAllowsArbitraryLoads` |
| لا HttpOverrides | ✅ | — |
| كتابات تتطلب JWT | ✅ | `hasJwtSession` + Secure Storage |
| RLS في المستودع | ✅ | `setup_all.sql` / `003` بملكية `auth.uid()` |
| `001`/`002` بلا سياسات كتابة مفتوحة | ✅ | بعد #29 |
| Certificate pinning | ⬜ اختياري | — |

### RLS الحي ✅ (تم التحقق 2026-08-04)

فحص سلوكي عبر REST (anon) يطابق `setup_all.sql`: قراءة 200 · رفض كتابة anon · تحديث 0 صفوف.  
التفاصيل: `docs/rls-live-verification.md` · السكربت: `scripts/verify_rls_live.sh`

### Medium — تصميم

`members` SELECT عام قد يكشف `auth_user_id` — يمكن لاحقاً View بدون العمود.

---

## 3) صلاحيات التطبيق

| المنصة | الصلاحيات | الحكم |
|--------|-----------|--------|
| Android | `INTERNET` + `ACCESS_NETWORK_STATE` فقط | ✅ جاهز 100% |
| iOS | لا Camera/Location/Contacts/Photos | ✅ جاهز 100% |
| `allowBackup="false"` | ✅ | — |

---

## 4) المصادقة والتخزين الآمن

| البند | الحالة |
|-------|--------|
| JWT في Secure Storage (Keychain/Keystore) | ✅ |
| كلمة المرور لا تُحفظ محلياً + `obscureText` | ✅ |
| تحقق ≥8 + حرف ورقم | ✅ |
| فصل ملف البذرة `u0` عن حساب JWT | ✅ بعد التحسينات |
| SQLite المجتمع plaintext | ⚠️ اختياري — مقبول لهذا النوع من المحتوى |

**جاهز 100%** لمتطلبات المتاجر الأساسية.

---

## 5) الطباعة في Release

| البند | الحالة |
|-------|--------|
| لا `print(` في `lib/` | ✅ |
| كل `debugPrint` تحت `kDebugMode` | ✅ |
| `CrashReporter` لا يطبع أسراراً في Release | ✅ |

---

## 6) الذاكرة والاستعلامات

| البند | الحالة |
|-------|--------|
| LIMIT على feed/discussions/courses/replies/enrolled/lessons | ✅ |
| حارس `mounted` | ✅ |
| Controllers/subscriptions تُلغى | ✅ |
| مزامنة بصفحات 200 + transaction | ✅ |
| لا ادعاء ملكية لمحتوى البذرة | ✅ |

---

## 7) معالجة الأخطاء

| البند | الحالة |
|-------|--------|
| `runZonedGuarded` + معالجات عامة | ✅ |
| شاشة فشل الإقلاع | ✅ |
| رسائل Auth عامة (بدون نص سيرفر خام) | ✅ |
| Crashlytics / Sentry | ❌ Should — `CrashReporter` جاهز للربط |

---

## 8) Offline

| البند | الحالة |
|-------|--------|
| راية offline + منع Auth/Sync | ✅ |
| auto-sync عند العودة | ✅ |
| فحص Reachability HTTPS حقيقي | ✅ |
| تقدّم الدورات محلي | ⚠️ بالتصميم حالياً |

---

## 9) الشاشات والاتجاهات

| البند | الحالة |
|-------|--------|
| Portrait مقفل (هاتف + iPad) | ✅ مقصود |
| Tablet rail ≥600 | ✅ |
| `pagePadding` + ellipsis على الشاشات الرئيسية/التفاصيل | ✅ |
| Autofill للبريد/كلمة المرور | ✅ |

---

## 10) الإصدار ومعرّف الحزمة

| المصدر | القيمة | الحالة |
|--------|--------|--------|
| `pubspec.yaml` | `1.0.5+6` | ✅ |
| Android versionName/Code | `1.0.5` / `6` | ✅ |
| iOS عبر Flutter | `FLUTTER_BUILD_NAME/NUMBER` | ✅ |
| Bundle / applicationId | `com.sabora.sabora` | ✅ |
| بناء Release | `--obfuscate` في السكربتات | ✅ |
| RunnerTests `1.0.4` | ⚠️ Low — هدف اختبار فقط |

---

## 11) الإنتاج vs التطوير + الروابط القانونية

| البند | الحالة |
|-------|--------|
| لا localhost / staging في Dart | ✅ |
| API الإنتاج موحّد | ✅ |
| روابط قانونية Telegraph | ✅ HTTP 200 |
| jsDelivr / raw.githubusercontent (المستودع عام) | ✅ HTTP 200 أيضاً |

**الصق في المتاجر (الافتراضي في التطبيق):**

- Privacy: https://telegra.ph/Saboora-Privacy-Policy-08-04  
- Terms: https://telegra.ph/Saboora-Terms-of-Service-08-04  

---

## يحتاج إصلاح / إجراء فوراً

| # | الشدة | الموضوع | الإجراء |
|---|--------|---------|---------|
| 1 | **High** | أسرار التوقيع في تاريخ Git + ريبو عام | دوّر المفتاح / Play App Signing · اختياري filter-repo |
| 2 | **High** | لا IPA موقّع | Mac + شهادة Apple |
| 3 | **Medium** | لصق روابط الخصوصية في Console | الصق روابط Telegraph |
| 4 | **Should** | Crash reporting | اربط Crashlytics داخل `CrashReporter` |

**لا Critical في شجرة `main` الحالية.**

---

## جاهز 100%

| المحور | جاهز |
|--------|------|
| لا أسرار في الشجرة المتتبَّعة | ✅ |
| HTTPS + منع cleartext + ATS | ✅ |
| صلاحيات الحد الأدنى | ✅ |
| JWT في Secure Storage | ✅ |
| `debugPrint` آمن في Release | ✅ |
| Offline + Reachability | ✅ |
| LIMIT / mounted / ملكية البذرة / UI متجاوب | ✅ |
| الإصدار `1.0.5+6` · `com.sabora.sabora` | ✅ |
| لا localhost/staging | ✅ |
| روابط قانونية عامة تعمل | ✅ |
| سياسات SQL الآمنة في المسار الموثّق | ✅ |
| RLS الحي يطابق `setup_all.sql` (anon) | ✅ |

---

## تعديلات مقترحة متبقية

### أ) ربط Crashlytics

```dart
// lib/utils/crash_reporter.dart — داخل فرع Release:
FirebaseCrashlytics.instance.recordFlutterFatalError(details);
```

### ب) مسح كلمة المرور بعد نجاح المصادقة

```dart
if (result.success) {
  _passwordController.clear();
}
```

### ج) تنظيف تاريخ المفتاح (على جهازك)

```bash
git filter-repo --path android/signing/sabora-release.keystore --invert-paths
# ثم دوّر المفتاح / اعتمد Play App Signing
```

---

## حكم النشر النهائي

| المنصة | الحكم |
|--------|--------|
| **Google Play Internal** | ✅ كود جاهز بعد مفتاح محلي/Play Signing + لصق الروابط القانونية |
| **App Store / TestFlight** | ⬜ يحتاج Mac + شهادة Apple |
| **Production عام** | بعد Internal/TestFlight + (مفضّل) Crash reporting |
