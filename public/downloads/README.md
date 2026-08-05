# تنزيلات سبوره

## Android
- **الملف المعتمد:** [`sabora.apk`](./sabora.apk)
- المسار العام: `/downloads/sabora.apk`
- الإصدار: `1.0.5+6` · `com.sabora.sabora`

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
