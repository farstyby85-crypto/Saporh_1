# تنزيلات سبوره

## Android (اختياري)
- **الملف:** [`sabora.apk`](./sabora.apk) — يظهر زر التحميل في الموقع فقط عند توفر ملف APK حقيقي
- المسار العام: `/downloads/sabora.apk`
- الإصدار: `1.0.5+6` · `com.sabora.sabora`
- نشر الموقع **لا يعتمد** على وجود APK

```bash
# اختياري — تضمين APK في الموقع
git lfs pull --include='public/downloads/sabora.apk'
# أو:
APK_SRC=build/app/outputs/flutter-apk/app-release.apk ./scripts/build_website.sh
```

## iOS
- **الملف المعتمد لزر التنزيل:** [`sabora.ipa`](./sabora.ipa)
- المسار العام: `/downloads/sabora.ipa`
- Bundle ID: `com.sabora.sabora`

### رفع IPA (على Mac)

```bash
DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh
cp build/ios/ipa/*.ipa public/downloads/sabora.ipa
./scripts/build_website.sh   # اختياري
```

حتى يتوفر `sabora.ipa`، صفحة الموقع توجّه مستخدمي iPhone إلى:
`/ios-install.html` (إضافة إلى الشاشة الرئيسية من Safari).
