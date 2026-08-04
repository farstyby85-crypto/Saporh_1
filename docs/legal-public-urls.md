# الروابط القانونية العامة — سبوره

المستودع **عام**؛ روابط jsDelivr تعمل مباشرة من ملفات `privacy/` و `terms/`.

| الصفحة | الرابط العام (افتراضي) |
|--------|-------------------------|
| سياسة الخصوصية | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html |
| شروط الاستخدام | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html |
| المصدر في المستودع | `privacy/index.html` · `terms/index.html` |

## مرآة GitHub Pages (اختياري)

بعد تفعيل Pages ونشر workflow `Deploy legal pages`:

| الصفحة | الرابط |
|--------|--------|
| سياسة الخصوصية | https://farstyby85-crypto.github.io/Saporh_1/privacy/ |
| شروط الاستخدام | https://farstyby85-crypto.github.io/Saporh_1/terms/ |

## أين تُستخدم

- `lib/config/contact_config.dart` — القيم الافتراضية
- `.env.example` / `.env.local.example`
- سكربتات البناء Android/iOS (`--dart-define`)
- Play Console / App Store Connect → Privacy Policy URL

## تحديث المحتوى لاحقاً

1. عدّل `privacy/index.html` و `terms/index.html` في المستودع وادمج على `main`
2. jsDelivr يتحدّث تلقائياً من `@main` (قد يلزم بضع دقائق للـ CDN)
3. إن استخدمت GitHub Pages: أعد تشغيل workflow `Deploy legal pages`
