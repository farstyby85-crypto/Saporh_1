# توقيع Android — سبوره

**لا ترفع** ملفات `.keystore` / `.p12` / `key.properties` / كلمات المرور إلى Git.

## ⚠️ عاجل — تدوير مفتاح الرفع

كلمات مرور/keystore ظهرت سابقاً في تاريخ Git العام (`b0d541a`). اعتبر المفتاح **مخترقاً**:

1. Google Play Console → App signing → **Request upload key reset**
2. ولّد keystore جديداً بكلمات مرور عشوائية ≥20 حرفاً (لا تستخدم `sabora-release-*`)
3. حدّث `android/key.properties` محلياً فقط
4. ارفع شهادة الرفع الجديدة إلى Play وانتظر الموافقة
5. اختياري بعد التدوير: تنظيف التاريخ بـ `git filter-repo`

## الإعداد المحلي

1. ضع ملف المفتاح خارج Git، مثلاً:
   - `android/app/sabora-release.keystore` (مُتجاهل عبر `.gitignore`)
2. أنشئ إعدادات Gradle:
   ```bash
   cp android/signing/key.properties.example android/key.properties
   ```
3. عبّئ `storePassword` / `keyPassword` / `storeFile` محلياً فقط.

## البناء

```bash
./scripts/build_android_release.sh
```

Gradle يقرأ `android/key.properties` أولاً، ثم `android/signing/key.properties` إن وُجد.

## Play App Signing (إلزامي عملياً)

1. فعّل **Play App Signing** في Google Play Console.
2. إن ظهر المفتاح أو كلمات المرور في تاريخ Git العام سابقاً: اعتبر مفتاح الرفع **مخترقاً** → أنشئ upload key جديداً و ارفعه عبر Play Console (Request upload key reset).
3. استخدم كلمات مرور قوية عشوائية (≥20 حرفاً) في `android/key.properties` فقط محلياً.
4. احفظ نسخة احتياطية مشفّرة للمفتاح خارج المستودع (مدير كلمات سر / خزنة).
5. تنظيف التاريخ اختياري بعد التدوير:
   ```bash
   git filter-repo --path android/signing/sabora-release.keystore --invert-paths
   # ثم force-push محسوب بعد موافقة الفريق
   ```
