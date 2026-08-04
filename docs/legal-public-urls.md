# الروابط القانونية العامة — سبوره

المستودع حالياً **Private**؛ لذلك الافتراضي صفحات عامة دائمة (Telegraph) وليست jsDelivr/GitHub Pages.

| الصفحة | الرابط العام (افتراضي) |
|--------|-------------------------|
| سياسة الخصوصية | https://telegra.ph/Saboora-Privacy-Policy-08-04 |
| شروط الاستخدام | https://telegra.ph/Saboora-Terms-of-Service-08-04 |
| المصدر في المستودع | `privacy/index.html` · `terms/index.html` |

## مرايا اختيارية (تتطلب مستودعاً عاماً + Pages)

| الصفحة | الرابط |
|--------|--------|
| jsDelivr privacy | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html |
| jsDelivr terms | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html |
| GitHub Pages privacy | https://farstyby85-crypto.github.io/Saporh_1/privacy/ |
| GitHub Pages terms | https://farstyby85-crypto.github.io/Saporh_1/terms/ |

## أين تُستخدم

- `lib/config/contact_config.dart` — القيم الافتراضية
- `.env.example` / `.env.local.example`
- سكربتات البناء Android/iOS (`--dart-define`)
- Play Console / App Store Connect → Privacy Policy URL

## تحديث المحتوى لاحقاً

1. عدّل `privacy/index.html` و `terms/index.html` في المستودع  
2. أعد نشر النسخة العامة (Telegraph أو استضافة أخرى)  
3. حدّث الروابط في `ContactConfig` إن تغيّر المسار  
