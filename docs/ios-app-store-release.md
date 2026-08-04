# نشر سبوره على App Store (iOS)

## الحالة الحالية (1.0.4+5)

| العنصر | القيمة |
|--------|--------|
| Bundle ID | `com.sabora.sabora` |
| الاسم الظاهر | سبوره |
| الحد الأدنى | iOS 13.0 |
| Podfile | `ios/Podfile` |
| Export | `ios/ExportOptions.plist` |
| سياسة الخصوصية | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html |
| الشروط | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html |

> بناء ملف `.ipa` **يتطلب Mac + Xcode**. لا يمكن إنتاج IPA من بيئة Linux للوكيل.

## على Mac — أوامر البناء

```bash
# مرة واحدة
sudo gem install cocoapods   # إن لزم
flutter pub get
cd ios && pod install && cd ..

# توقيع: افتح ios/Runner.xcworkspace → Signing & Capabilities → Team
# Bundle ID: com.sabora.sabora

./scripts/build_ios_release.sh

# أو يدوياً:
flutter build ipa --release \
  --export-options-plist=ios/ExportOptions.plist \
  --dart-define=SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad \
  --dart-define=PRIVACY_POLICY_URL=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html \
  --dart-define=TERMS_URL=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html
```

الناتج المتوقع: `build/ios/ipa/*.ipa`

## رفع إلى App Store Connect

1. افتح [App Store Connect](https://appstoreconnect.apple.com) → أنشئ التطبيق **سبوره**
2. Bundle ID: `com.sabora.sabora`
3. ارفع عبر Xcode Organizer أو Transporter أو:
   ```bash
   xcrun altool --upload-app --type ios -f build/ios/ipa/*.ipa \
     --apiKey KEY --apiIssuer ISSUER
   ```
4. لقطات: `docs/store-screenshots/iphone-6.7/` و `iphone-6.5/`
5. سياسة الخصوصية + الشروط (الروابط أعلاه)
6. `ITSAppUsesNonExemptEncryption = false` مضبوط في `Info.plist`

## ملفات iOS في المستودع

| ملف | الغرض |
|-----|--------|
| `ios/Podfile` | CocoaPods + iOS 13 |
| `ios/ExportOptions.plist` | تصدير App Store Connect |
| `ios/Runner/Info.plist` | الاسم، الاتجاهات، Snapchat queries، التشفير |
| `scripts/build_ios_release.sh` | سكربت بناء IPA على Mac |
