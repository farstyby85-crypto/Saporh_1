# موقع سبوره على الويب

## المسارات العامة

| المسار | المحتوى |
|--------|---------|
| `/` | الصفحة الرئيسية (هبوط + أزرار) |
| `/app/` | تطبيق Flutter على الويب |
| `/downloads/sabora.apk` | **APK أندرويد (اختياري)** — الزر يظهر عند توفر الملف فقط |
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

## إصلاح أعطال شائعة

1. **شاشة بيضاء / تعطل Chrome على `/app/`**
   - أعد البناء: `./scripts/build_website.sh`
   - شغّل السيرفر الصحيح: `./scripts/serve_website.sh` (يرسل ترويسات COOP/COEP)
   - لا تخدم `build/web` وحدها من جذر مختلف عن الموقع

2. **الروابط تنكسر تحت مجلد فرعي**
   - `public/app/index.html` يضبط `<base>` ديناميكياً حسب المسار

3. **قاعدة بيانات الويب**
   - تستخدم `databaseFactoryFfiWebBasicWebWorker` (بدون SharedArrayBuffer إلزامي)
