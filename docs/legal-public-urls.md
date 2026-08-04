# الروابط القانونية العامة — سبوره

بعد جعل المستودع **Private** توقّفت روابط jsDelivr/GitHub Pages عن العمل.
تم نشر نسخ عامة دائمة (HTTPS) للاستخدام في المتاجر والتطبيق:

| الصفحة | الرابط العام |
|--------|---------------|
| سياسة الخصوصية | https://telegra.ph/Saboora-Privacy-Policy-08-04 |
| شروط الاستخدام | https://telegra.ph/Saboora-Terms-of-Service-08-04 |
| المصدر في المستودع | `privacy/index.html` · `terms/index.html` |

## أين تُستخدم

- `lib/config/contact_config.dart` — القيم الافتراضية
- `.env.example` / `.env.local.example`
- سكربتات البناء Android/iOS (`--dart-define`)
- Play Console / App Store Connect → Privacy Policy URL

## تحديث المحتوى لاحقاً

1. عدّل `privacy/index.html` و `terms/index.html` في المستودع  
2. أعد النشر على Telegraph (أو فعّل GitHub Pages)  
3. حدّث الروابط في `ContactConfig` إن تغيّر المسار  
