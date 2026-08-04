# توقيع Android — سبوره

**لا ترفع** ملفات `.keystore` / `.p12` / `key.properties` / كلمات المرور إلى Git.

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

## Play App Signing

يُفضّل تفعيل **Play App Signing** في Google Play Console والاحتفاظ بنسخة احتياطية مشفّرة للمفتاح خارج المستودع.
