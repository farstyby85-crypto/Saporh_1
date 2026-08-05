# موقع سبوره على الويب

## المسارات العامة

| المسار | المحتوى |
|--------|---------|
| `/` | الصفحة الرئيسية (هبوط + أزرار) |
| `/app/` | تطبيق Flutter على الويب |
| `/downloads/sabora.apk` | **APK أندرويد** |
| `/downloads/sabora.ipa` | **IPA لـ iOS** (بعد البناء على Mac) |
| `/ios-install.html` | دليل تثبيت iPhone + تنزيل IPA |
| `/privacy/` | سياسة الخصوصية |
| `/terms/` | الشروط والأحكام |

أزرار التنزيل:

```html
href="./downloads/sabora.apk"
href="./downloads/sabora.ipa"
href="./ios-install.html"
```

## التشغيل المحلي

```bash
./scripts/build_website.sh   # اختياري لإعادة البناء
./scripts/serve_website.sh
```

ثم افتح: http://127.0.0.1:8080/
