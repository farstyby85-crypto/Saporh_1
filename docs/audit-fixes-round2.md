# إصلاحات فحص المتاجر — الجولة 2

تاريخ: 2026-08-04

## ما تم إصلاحه

| البند | التغيير |
|-------|---------|
| Critical: أسرار التوقيع في Git | حُذفت keystore/p12/cer/`key.properties`/`CREDENTIALS.txt` من التتبع؛ بقي `README` + `key.properties.example` |
| High: روابط قانونية + مستودع Private | الافتراضي عاد إلى Telegraph (HTTP 200) |
| High: سياسات SQL المفتوحة | أُزيلت من `001`؛ `002` لم يعد يمنح كتابة عامة — اترك الكتابة لـ `003` / `setup_all.sql` |
| Medium: `setState` بعد dispose | حارس `mounted` في `HomeScreen` |
| Medium: LIMIT للاستعلامات | feed/discussions/courses/replies |
| Medium: رسائل Auth الخام | رسالة عامة ثابتة |
| Medium: overflow نصوص | `Flexible`/`ellipsis` في Home + Discussions |
| Medium: padding متجاوب | `pagePadding` في Home/Courses/Discussions |
| Low: `FlutterError.presentError` في Release | يعمل في Debug فقط |
| Medium: ادعاء ملكية الردود بالاسم | أُزيل (خطر تصادم الأسماء) |
| أداء مزامنة | صفحة السحب داخل transaction SQLite |

## ما يبقى يدوياً

- بناء IPA على Mac + شهادة Apple  
- لصق روابط Telegraph في Play / App Store Console  
- الاحتفاظ بنسخة المفتاح محلياً / Play App Signing (نسخة احتياطية في بيئة الوكيل: `/opt/cursor/artifacts/android-signing-backup/`)  
- Crashlytics/Sentry (اختياري)  
