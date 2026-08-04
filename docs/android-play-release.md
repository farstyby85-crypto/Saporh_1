# نشر سبوره على Google Play (Android)

## الحالة الحالية (1.0.4+5)

| العنصر | الحالة |
|--------|--------|
| `applicationId` | `com.sabora.sabora` |
| توقيع Release | `android/key.properties` + `sabora-release.keystore` |
| أيقونة Adaptive | جاهزة |
| شاشة الإطلاق | شعار على خلفية تركواز |
| AAB / APK | يُبنى بـ `flutter build appbundle --release` |
| سياسة الخصوصية (عامة) | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html |
| الشروط | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html |

## أوامر البناء

```bash
# تأكد من وجود android/key.properties (غير مرفوع لـ Git)
cp android/key.properties.example android/key.properties
# ضع كلمات المرور ومسار المفتاح

flutter pub get
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY \
  --dart-define=PRIVACY_POLICY_URL=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html \
  --dart-define=TERMS_URL=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html

# الناتج:
# build/app/outputs/bundle/release/app-release.aab
```

APK للتجربة الداخلية:

```bash
flutter build apk --release
```

## خطوات Google Play Console

1. أنشئ تطبيقاً جديداً — الاسم: **سبوره** — اللغة الافتراضية: العربية
2. Package name: `com.sabora.sabora` (ثابت بعد أول رفع)
3. ارفع `app-release.aab` في Production أو Internal testing
4. سياسة الخصوصية: الصق رابط jsDelivr أعلاه (أو GitHub Pages بعد التفعيل)
5. تصنيف المحتوى + الجمهور المستهدف (تعليمي)
6. لقطات شاشة هاتف (على الأقل هاتفان) — من `docs/screenshots/` كبداية ثم التقط من جهاز حقيقي
7. أيقونة المتجر 512×512: `docs/screenshots/play-icon-512.png`
8. احفظ مفتاح التوقيع خارج Git — بدونه لا تُحدَّث التطبيق لاحقاً

## قبل الإطلاق العام

- [x] لصق `SUPABASE_ANON_KEY` الحقيقي في البناء (publishable في `.env.example`)
- [x] تشغيل `supabase/setup_all.sql` على المشروع (الجداول تستجيب REST 200)
- [ ] تفعيل Email في Supabase Auth
- [ ] تفعيل GitHub Pages (اختياري لكنه أفضل من jsDelivr)
- [ ] اختبار Internal testing على أجهزة حقيقية
- [ ] تجهيز وصف المتجر القصير/الكامل بالعربية

## ناتج البناء (وكيل)

| الملف | المسار |
|--------|--------|
| AAB | `/opt/cursor/artifacts/android-release/sabora-1.0.4-release.aab` |
| APK | `/opt/cursor/artifacts/android-release/sabora-1.0.4-release.apk` |

إعادة البناء محلياً / في الوكيل:

```bash
source scripts/android_env.sh   # Flutter + Android SDK على /opt
./scripts/build_android_release.sh
```

> مفتاح التوقيع المستخدم في بناء الوكيل مُولَّد حديثاً. إن سبق رفع التطبيق لمتجر Play بمفتاح آخر، استخدم المفتاح الأصلي للتحديثات.
