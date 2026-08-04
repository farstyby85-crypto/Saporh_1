# مفتاح توقيع Android (سبوره)

> المستودع يجب أن يبقى **Private**. لا تجعل المستودع عاماً وفي داخله هذا المجلد.

## الملفات

| ملف | الوصف |
|-----|--------|
| `sabora-release.keystore` | JKS |
| `sabora-release.p12` | PKCS12 |
| `sabora-release.cer` | الشهادة العامة |
| `key.properties` | إعدادات Gradle |
| `CREDENTIALS.txt` | كلمات المرور + البصمات |

## تفعيل البناء المحلي

```bash
cp android/signing/key.properties android/key.properties
# storeFile يشير إلى signing/sabora-release.keystore — جاهز
```

أو:

```bash
cp android/signing/sabora-release.keystore android/app/
# وعدّل android/key.properties:
# storeFile=sabora-release.keystore
```

## بيانات الدخول

- **alias:** `sabora`
- **storePassword:** `sabora-release-store`
- **keyPassword:** `sabora-release-key`
