# تقرير فحص جاهزية النشر — سبوره (Saboora) 1.0.5+6

**التاريخ:** 2026-08-04  
**النطاق:** Google Play / App Store readiness + أمان + جودة  
**الحكم العام:** **إصلاحات التدقيق مطبّقة في الكود — راجع يدوي: Email Auth + مفتاح Play + IPA على Mac**

| المحور | الحالة |
|--------|--------|
| أسرار مدمجة خطرة (`service_role` / كلمات سر) | ✅ لا يوجد في Git |
| HTTPS / منع Cleartext | ✅ جاهز |
| صلاحيات التطبيق | ✅ جاهز (حد أدنى) |
| تخزين الجلسة محلياً | ✅ Secure Storage (Keychain/Keystore) |
| `print` / تسريب Debug في Release | ✅ جاهز |
| مزامنة / فقدان بيانات محلية | ✅ حفظ progress/completed محلياً |
| Offline | ✅ + مزامنة تلقائية عند العودة |
| إصدار Version | ✅ `1.0.4+5` |
| روابط الإنتاج | ✅ defaults إنتاج في الكود |
| بناء iOS IPA | ⚠️ يحتاج Mac |

---

## 1) Critical / High — أصلح فوراً

### C1 — سحب المزامنة يكتب فوق تقدّم الدورات المحلي
**الخطورة:** Critical (فقدان بيانات مستخدم)  
**الملف:** `lib/sync/supabase_sync_service.dart`

الدفع (`_pushOwnedContent`) لا يرسل `courses` / `lessons`، بينما السحب يستبدل `progress` و `completed` من السحابة (غالباً 0).

**تعديل مقترح:** عند الكتابة المحلية، لا تستبدل تقدّم المستخدم:

```dart
Future<void> _writeCourse(Map<String, dynamic> row) async {
  final id = row['id'] as String;
  final existing = await _database.db.query(
    'courses', where: 'id = ?', whereArgs: [id], limit: 1,
  );
  final localProgress = existing.isEmpty
      ? 0.0
      : (existing.first['progress'] as num?)?.toDouble() ?? 0;
  final remoteProgress = (row['progress'] as num?)?.toDouble() ?? 0;

  await _database.db.insert(
    'courses',
    {
      // ... الحقول الأخرى من row
      'progress': localProgress > remoteProgress ? localProgress : remoteProgress,
      // ...
    },
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
}
```

الأفضل طويل الأمد: جدول تقدّم لكل مستخدم (`user_course_progress`) بدل حقل عام على `courses`.

---

### C2 — Realtime يعيد إنشاء التبويب بالكامل
**الخطورة:** High (فقدان حالة UI + أداء)  
**الملف:** `lib/screens/shell_screen.dart` ~51–61

```dart
key: ValueKey('$_index-$tick'), // كل tick = إعادة إنشاء الشاشة
```

**تعديل مقترح:**

```dart
Widget _pageForIndex() {
  return switch (_index) {
    0 => const HomeScreen(),
    1 => const CoursesScreen(),
    2 => const DiscussionsScreen(),
    _ => const ProfileScreen(),
  };
}
```

وحدّث القوائم عبر `ValueListenableBuilder` / استدعاء `_refresh()` داخل الشاشات دون تغيير `Key`.

---

### C3 — جلسة JWT في SharedPreferences وليس Secure Storage
**الخطورة:** High (على أجهزة مكسورة/نسخ احتياطي غير محمي)  
**الملف:** `lib/sync/supabase_sync_service.dart` (`Supabase.initialize`)  
**ملاحظة:** Android يعطّل backup (`allowBackup=false`) — يخفف الخطر لكن لا يلغيه.

**تعديل مقترح:** أضف `flutter_secure_storage` وخزّن الجلسة عبر LocalStorage مخصص:

```dart
await Supabase.initialize(
  url: SupabaseConfig.url,
  publishableKey: SupabaseConfig.anonKey,
  authOptions: FlutterAuthClientOptions(
    localStorage: SecureLocalStorage(), // Keychain / EncryptedSharedPreferences
  ),
);
```

---

### C4 — مفتاح التوقيع Android مُولَّد في الوكيل بكلمات مرور ضعيفة
**الخطورة:** High (إن استُخدم للإنتاج)  
**الملفات:** `android/key.properties` + `sabora-release.keystore` (غير مرفوعة لـ Git)

- كلمات المرور الحالية ضعيفة وقابلة للتخمين.
- إن رُفع AAB بهذا المفتاح إلى Play، احتفظ بنسخة آمنة خارج Git.
- إن وُجد مفتاح Play أصلي سابق، **لا تستبدله**.

---

## 2) Medium — يُفضّل قبل الإطلاق

| # | المشكلة | أين | مقترح |
|---|---------|-----|--------|
| M1 | سحب بدون صفحات (`.select()` كامل) | `supabase_sync_service.dart` `_pullTable` | `.range()` + transaction محلية |
| M2 | إعادة تحميل في كل `didChangeDependencies` | معظم الشاشات | تحميل مرة في `initState` |
| M3 | رسالة خطأ anon pull مضلّلة | `syncNow` سطر ~244 | رسالة شبكة/إعداد بدل `authRequiredMessage` |
| M4 | لا طابور مزامنة عند العودة للإنترنت | sync + connectivity | استدعاء `syncNow` عند `onReconnected` |
| M5 | لا فحص اتصال قبل تسجيل الدخول | `supabase_auth_service.dart` | إن `!isOnline` أظهر رسالة Offline |
| M6 | لا Certificate Pinning | الشبكة | اختياري لـ `*.supabase.co` |
| M7 | تعارض اتجاهات iPad | Info.plist vs `SystemChrome` portrait | وحّد السياسة |
| M8 | كلمة مرور ≥ 6 فقط | `validators.dart` | طول 8+ + تعقيد خفيف |
| M9 | بناء Release بلا `--dart-define` يترك Supabase فارغاً | `SupabaseConfig` | استخدم دائماً سكربتات البناء أو ثبّت defaults إنتاج |

---

## 3) جاهز 100% ✅

### أسرار Hardcoded
- لا يوجد `service_role` / AWS / مفاتيح خاصة في المستودع.
- المفتاح الموجود هو **publishable/anon** فقط (مصمم للعميل) في `.env.example`.
- `.gitignore` يستثني `.env.local` و`*.keystore` و`key.properties`.

### الشبكة / TLS
- كل اتصالات التطبيق عبر HTTPS (`supabase_flutter`).
- Android: `cleartextTrafficPermitted="false"` في `network_security_config.xml`.
- iOS: لا استثناءات ATS.
- لا `localhost` في كود Dart للتشغيل.

### الصلاحيات
- Android: `INTERNET` + `ACCESS_NETWORK_STATE` فقط.
- لا كاميرا / موقع / جهات اتصال / تخزين.
- iOS: لا Usage Descriptions حسّاسة غير لازمة.
- `allowBackup="false"` + data extraction rules.

### Debug prints
- لا `print(` في `lib/`.
- كل `debugPrint` محمي بـ `kDebugMode`.

### Offline
- `ConnectivityService` + شريط تنبيه `ConnectivityGate`.
- القراءة/الكتابة المحلية تعمل بدون إنترنت.
- `syncNow` يرفض بأمان عند Offline.

### الإصدار والمعرّفات
| | القيمة |
|--|--------|
| `pubspec.yaml` | `1.0.4+5` |
| Android `applicationId` | `com.sabora.sabora` |
| iOS Bundle ID | `com.sabora.sabora` |
| versionName / CFBundleShortVersionString | من Flutter `1.0.4` |
| versionCode / CFBundleVersion | `5` |

### واجهات / RTL
- لغة عربية افتراضية + `Directionality.rtl`.
- `PhoneSafeArea` / breakpoints للهاتف والتابلت.
- تقييد مقياس النص `0.9–1.25`.
- هواتف: portrait فقط (مستقر).

### الإنتاج
- URL الإنتاج: `https://rpcdbplmlfryajoonyzb.supabase.co`
- سكربتات البناء تمرّر المفتاح العام عبر `dart-define`.

---

## 4) قائمة تحقق المتاجر

### Google Play
| بند | حالة |
|-----|------|
| AAB موقّع Release | ✅ بُني (`sabora-1.0.4-release.aab`) |
| applicationId ثابت | ✅ |
| صلاحيات الحد الأدنى | ✅ |
| سياسة خصوصية عامة | ✅ jsDelivr |
| لقطات شاشة | ✅ `docs/store-screenshots/` |
| RLS على Supabase | ✅ (تحقق من تشغيل `setup_all.sql`) |
| Email Auth مفعّل في لوحة Supabase | ⬜ يدوي |
| إصلاح C1/C2 قبل إطلاق عام | ⬜ |

### App Store
| بند | حالة |
|-----|------|
| Bundle ID / Info.plist | ✅ |
| Podfile + ExportOptions | ✅ |
| ملف IPA | ⬜ يحتاج Mac + Team |
| لقطات iPhone | ✅ |
| Encryption export (`ITSAppUsesNonExemptEncryption=false`) | ✅ |
| Privacy Policy URL | ✅ |

---

## 5) ملخص تنفيذي

**لا تطلق للإنتاج العام قبل:**
1. إصلاح عدم الكتابة فوق تقدّم الدورات (C1)
2. إيقاف إعادة إنشاء التبويبات عند Realtime (C2)
3. تأمين تخزين جلسة المصادقة (C3)
4. التأكد من مفتاح توقيع Play النهائي وحفظه خارج Git (C4)
5. تفعيل Email في Supabase Auth يدوياً

**يمكنك المتابعة بثقة في:** الصلاحيات، HTTPS، غياب الأسرار الخطرة من Git، نسخة الإصدار، Offline الأساسي، وغياب prints في Release.
