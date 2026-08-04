# تقرير فحص جاهزية النشر — سبوره (Saboora) 1.0.5+6

**التاريخ:** 2026-08-04 (إعادة فحص بعد إصلاحات التدقيق)  
**الفرع:** `cursor/audit-fixes-828d`  
**التحقق الآلي:** `flutter analyze lib` ✅ · `flutter test` 6/6 ✅  

## الحكم العام

**جاهز للنشر من ناحية كود التطبيق** — لا توجد ثغرات Critical مفتوحة في الكود المتتبَّع.

المتبقي **تشغيلي/يدوي** فقط: مفتاح توقيع Play النهائي · تفعيل Email Auth في Supabase · بناء IPA على Mac.

| المحور | الحالة |
|--------|--------|
| 1. أسرار مدمجة (Hardcoded Secrets) | ✅ جاهز 100% |
| 2. API / SSL-TLS | ✅ جاهز 100% |
| 3. صلاحيات التطبيق | ✅ جاهز 100% |
| 4. Secure Storage للجلسة | ✅ جاهز 100% |
| 5. print / تسريب Debug في Release | ✅ جاهز 100% |
| 6. Memory / أداء المزامنة | ✅ جاهز (مع تحسينات اختيارية) |
| 7. Error Handling | ✅ جاهز 100% |
| 8. Offline | ✅ جاهز 100% |
| 9. الشاشات / الاتجاهات / RTL | ✅ جاهز 100% |
| 10. Version Code & Name | ✅ `1.0.5+6` |
| 11. روابط الإنتاج | ✅ جاهز 100% |

---

## 1) Critical / يحتاج إجراء فوراً (تشغيلي — خارج الكود)

### C-OPS1 — مفتاح توقيع Android للإنتاج
**الخطورة:** High (تشغيلي)  
**الحالة:** ملف `android/key.properties` + keystore **غير مرفوعين لـ Git** (صحيح)، لكن نسخة الوكيل تستخدم كلمات مرور ضعيفة.

**المطلوب منك:**
1. إن سبق رفع التطبيق لـ Play بمفتاح آخر → **استخدم المفتاح الأصلي فقط**.
2. إن كان هذا أول رفع → أنشئ keystore بكلمات مرور قوية واحفظه خارج Git ونسخ احتياطي آمن.
3. لا ترفع `service_role` أو كلمات سر التوقيع إلى المستودع أبداً.

### C-OPS2 — تفعيل Email في Supabase Auth
لوحة التحكم → Authentication → Providers → Email: **فعّل** (وتعطيل Confirm email اختيارياً أثناء التجربة).

### C-OPS3 — بناء IPA
يتطلب Mac + Xcode + Team:

```bash
./scripts/build_ios_release.sh
```

---

## 2) جاهز 100% — تفاصيل المحاور

### 2.1 Hardcoded Secrets ✅
| فحص | نتيجة |
|-----|--------|
| `service_role` / مفاتيح خاصة / JWT secrets في `lib/` | غير موجود |
| مفتاح publishable/anon في الكود | مقصود للعميل (`SupabaseConfig.productionAnonKey`) |
| `.env.local` / `*.keystore` / `key.properties` | مستثناة عبر `.gitignore` |

```18:21:lib/sync/supabase_config.dart
  static const productionUrl =
      'https://rpcdbplmlfryajoonyzb.supabase.co';
  static const productionAnonKey =
      'sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad';
```

> المفتاح العام (anon) يظهر في العميل دائماً — الحماية عبر RLS وليس إخفاء المفتاح.

---

### 2.2 Endpoints / SSL-TLS ✅
| فحص | نتيجة |
|-----|--------|
| اتصالات التطبيق | HTTPS عبر `supabase_flutter` فقط |
| Android cleartext | `cleartextTrafficPermitted="false"` |
| iOS ATS | لا استثناءات `NSAllowsArbitraryLoads` |
| `localhost` في `lib/` | غير موجود |

**تحسين اختياري (Medium):** Certificate Pinning لـ `*.supabase.co` — غير مطلوب لمعظم تطبيقات المستهلك.

---

### 2.3 Permissions ✅
**Android** (`AndroidManifest.xml`):
- `INTERNET`
- `ACCESS_NETWORK_STATE`  
لا كاميرا / موقع / جهات اتصال / تخزين.

**iOS:** لا Usage Descriptions حسّاسة غير لازمة.  
`allowBackup="false"` + data extraction rules.

---

### 2.4 Secure Storage ✅
جلسة Supabase تُحفظ عبر Keychain / Keystore:

```64:69:lib/sync/supabase_sync_service.dart
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureSessionLocalStorage(),
      ),
```

كلمة المرور لا تُخزَّن محلياً — تُرسل فقط إلى Auth.  
سياسة كلمة المرور: ≥ 8 أحرف + حرف ورقم.

---

### 2.5 Debug prints ✅
- لا `print(` في `lib/`
- كل `debugPrint` تحت `kDebugMode`
- واجهة خطأ التشغيل لا تعرض stack في Release

---

### 2.6 Memory / أداء ✅
| بند | الحالة |
|-----|--------|
| Controllers / Timers / subscriptions | تُلغى في `dispose` |
| Realtime remount | **مُصلح** — `ValueKey(_index)` فقط |
| تحديث القوائم | `RealtimeRefreshMixin` |
| سحب المزامنة | صفحات `.range(200)` |
| تقدّم الدورات | `max(local, remote)` — لا يُمسح عند السحب |
| Soft pull | جداول المجتمع فقط (بدون courses/lessons) |

**تحسين اختياري:** `LIMIT` على استعلامات SQLite المحلية للفيد عند نمو البيانات؛ جدول تقدّم لكل مستخدم متعدد الأجهزة.

---

### 2.7 Error Handling ✅
- `runZonedGuarded` + `FlutterError.onError` + `PlatformDispatcher.onError`
- رسائل عربية للمصادقة / الشبكة / RLS
- فشل سحب anon لم يعد يُعرض كرسالة «سجّل الدخول» مضلّلة

**تحسين اختياري:** Crash reporting (Sentry/Firebase Crashlytics).

---

### 2.8 Offline ✅
- شريط تنبيه + SnackBars (`ConnectivityGate`)
- المزامنة ترفض بأمان عند انقطاع الشبكة
- فحص اتصال قبل تسجيل الدخول/التسجيل
- مزامنة تلقائية عند عودة الشبكة
- المحتوى المحلي (SQLite) يعمل بدون إنترنت

**فجوة معمارية معروفة (Medium، ليست Critical):** لا طابور عمليات فاشلة منفصل؛ تقدّم الدورات محلي (غير متزامن بين أجهزة متعددة).

---

### 2.9 الشاشات / الاتجاهات / RTL ✅
- `Directionality.rtl` + `locale: ar`
- Breakpoints: compact `<380` · tablet `≥600` · NavigationRail
- Text scale clamp `0.9–1.25`
- Portrait موحّد: Flutter + Android + iPhone + iPad

---

### 2.10 Version ✅

| | القيمة |
|--|--------|
| `pubspec.yaml` | `1.0.5+6` |
| Android versionName / versionCode | من Flutter → `1.0.5` / `6` |
| iOS CFBundleShortVersionString / CFBundleVersion | `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)` |
| applicationId / Bundle ID | `com.sabora.sabora` |

---

### 2.11 Production API ✅
| URL | الاستخدام |
|-----|-----------|
| `https://rpcdbplmlfryajoonyzb.supabase.co` | API الإنتاج (افتراضي في الكود) |
| jsDelivr privacy/terms | روابط قانونية عامة (HTTP 200، مستودع عام) |
| لا staging/localhost في Dart | ✅ |

---

## 3) قائمة تحقق المتاجر

### Google Play
| بند | حالة |
|-----|------|
| AAB 1.0.5 | ✅ `/opt/cursor/artifacts/android-release/sabora-1.0.5-release.aab` |
| صلاحيات الحد الأدنى | ✅ |
| HTTPS / no cleartext | ✅ |
| سياسة خصوصية | ✅ |
| لقطات | ✅ `docs/store-screenshots/` |
| مفتاح توقيع نهائي قوي | ⬜ يدوي |
| Email Auth | ⬜ يدوي |
| Internal testing | ⬜ يدوي |

### App Store
| بند | حالة |
|-----|------|
| Bundle ID / Info.plist / Podfile | ✅ |
| ExportOptions + سكربت البناء | ✅ |
| IPA | ⬜ Mac + Team |
| لقطات iPhone | ✅ |
| Encryption declaration | ✅ `ITSAppUsesNonExemptEncryption=false` |

---

## 4) تحسينات مقترحة (غير حاجزة)

```dart
// 1) Pagination محلية للفيد (عند كبر الحجم)
await db.query('posts', orderBy: 'created_at DESC', limit: 50);

// 2) Certificate pinning (اختياري) عبر http client مخصص لـ supabase

// 3) Crashlytics في main بعد التهيئة
// await FirebaseCrashlytics.instance.recordError(error, stack);
```

---

## 5) ملخص تنفيذي

**أصلح في الكود (تم):** فقدان تقدّم الدورات · Realtime remount · Secure Storage · سحب مقسّم · Offline/Auth · كلمة مرور أقوى · defaults الإنتاج · اتجاهات iPad.

**أصلح يدوياً قبل الإطلاق العام:**
1. مفتاح توقيع Play النهائي (قوي + نسخة احتياطية)
2. تفعيل Email في Supabase
3. بناء ورفع IPA من Mac
4. اختبار Internal على أجهزة حقيقية
