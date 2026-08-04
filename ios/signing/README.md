# توقيع iOS (سبوره) — `com.sabora.sabora`

> شهادات Apple **لا تُنشأ على Linux**. يجب استخراجها من **Mac + حساب Apple Developer**.  
> المستودع Private — ضع ملفات التوقيع هنا بعد التصدير.

## ما تحتاجه

| الملف | المصدر |
|--------|--------|
| `AppleDistribution.p12` | شهادة Apple Distribution من Keychain |
| `Saboora_AppStore.mobileprovision` | ملف التزويد App Store من Developer Portal |
| `AuthKey_XXXXXXXXXX.p8` | (اختياري) مفتاح App Store Connect API للرفع |
| `team.env` | Team ID + معلومات الحساب |

## الطريقة الأسهل (تلقائي في Xcode)

لا تحتاج حفظ ملفات يدوياً إذا بنيت على نفس الـ Mac:

```bash
open ios/Runner.xcworkspace
# Runner → Signing & Capabilities → Team → Automatic
DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh
```

## استخراج الملفات يدوياً (نسخ احتياطي / CI)

### 1) على Mac — أنشئ الشهادة

1. افتح [developer.apple.com/account/resources/certificates](https://developer.apple.com/account/resources/certificates/list)
2. **+** → **Apple Distribution**
3. اتبع التعليمات (Certificate Signing Request من Keychain Access)
4. حمّل `.cer` وافتحه ليدخل Keychain

### 2) صدّر `.p12` من Keychain

```bash
# أو من الواجهة:
# Keychain Access → My Certificates → Apple Distribution: ...
# Right click → Export → .p12 → ضع كلمة مرور قوية
```

احفظ كـ:

```
ios/signing/AppleDistribution.p12
```

### 3) ملف التزويد (Provisioning Profile)

1. [Profiles](https://developer.apple.com/account/resources/profiles/list) → **+**
2. **App Store Connect** → App ID = `com.sabora.sabora`
3. اختر شهادة Distribution
4. حمّل الملف إلى:

```
ios/signing/Saboora_AppStore.mobileprovision
```

### 4) سجّل بيانات الفريق

```bash
cp ios/signing/team.env.example ios/signing/team.env
# عدّل TEAM_ID وكلمة مرور الـ p12
```

Team ID من: [Membership](https://developer.apple.com/account) → Team ID

### 5) سكربت مساعدة على Mac

```bash
./scripts/export_ios_signing_mac.sh
```

يطبع تعليمات ويجهّز المجلد؛ التصدير النهائي للشهادة يتم من Keychain (يتطلب موافقة المستخدم).

## البناء بتوقيع يدوي (بعد وضع الملفات)

```bash
# على Mac:
export DEVELOPMENT_TEAM=XXXXXXXXXX
export IOS_DIST_P12_PASSWORD='كلمة_مرور_p12'
./scripts/build_ios_release.sh
```

أو استخدم Automatic Signing كما في الأعلى (أبسط).

## تحذير أمني

- لا تجعل المستودع **Public** وهذه الملفات موجودة.
- كلمة مرور الـ `.p12` لا تُرفع إن لم تكن المستودع خاصاً وموثوقاً.
- إن الملفات غير موجودة بعد — هذا طبيعي حتى تصدّرها من Mac.
