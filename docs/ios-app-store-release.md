# نشر سبوره على App Store (iOS) — بناء IPA على Mac

## الحالة الحالية (1.0.5+6)

| العنصر | القيمة |
|--------|--------|
| Bundle ID | `com.sabora.sabora` |
| الاسم الظاهر | سبوره |
| الحد الأدنى | iOS 13.0 |
| الإصدار | `1.0.5` (build `6`) |
| Podfile | `ios/Podfile` |
| Export | `ios/ExportOptions.plist` |
| سياسة الخصوصية | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html |
| الشروط | https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html |

> **مهم:** بناء ملف `.ipa` يتطلب **Mac + Xcode**. لا يمكن إنتاجه من بيئة Linux.

---

## خطوات سريعة على Mac

### 1) مرة واحدة — التثبيت

```bash
# Flutter: https://docs.flutter.dev/get-started/install/macos
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept
sudo gem install cocoapods
```

افتح Xcode → **Settings → Accounts** → أضف Apple ID (حساب Developer مدفوع لرفع App Store).

### 2) استنساخ المشروع

```bash
git clone https://github.com/farstyby85-crypto/Saporh_1.git
cd Saporh_1
```

### 3) (موصى به) تعيين Team يدوياً مرة

```bash
open ios/Runner.xcworkspace
```

في Xcode:
1. اختر هدف **Runner**
2. **Signing & Capabilities**
3. Team = فريقك
4. Bundle Identifier = `com.sabora.sabora`

اعرف **Team ID** من: [developer.apple.com/account](https://developer.apple.com/account) → Membership details.

### 4) بناء IPA

```bash
# مع Team ID (موصى به)
DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh

# أو بعد اختيار Team في Xcode:
./scripts/build_ios_release.sh
```

الناتج:

```
build/ios/ipa/*.ipa
```

### 5) الرفع إلى App Store Connect

```bash
open -a Transporter build/ios/ipa/*.ipa
```

أو من Xcode: **Window → Organizer → Distribute App**.

ثم في [App Store Connect](https://appstoreconnect.apple.com):
1. أنشئ التطبيق **سبوره**
2. Bundle ID: `com.sabora.sabora`
3. ارفع اللقطات من `docs/store-screenshots/iphone-6.7/` و `iphone-6.5/`
4. الصق روابط الخصوصية والشروط أعلاه

---

## أمر يدوي بديل

```bash
flutter pub get
cd ios && pod install && cd ..

flutter build ipa --release \
  --export-options-plist=ios/ExportOptions.plist \
  --dart-define=SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad \
  --dart-define=PRIVACY_POLICY_URL=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html \
  --dart-define=TERMS_URL=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html
```

---

## استكشاف الأخطاء

| خطأ | الحل |
|-----|------|
| `No Accounts` / Signing | Xcode → Accounts → أضف Apple ID |
| `Failed to create provisioning profile` | سجّل Bundle ID في Apple Developer أو فعّل Automatic Signing |
| `CocoaPods not installed` | `sudo gem install cocoapods` ثم `cd ios && pod install` |
| `xcode-select` path | `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` |
| Bitcode / archive | السكربت يعطّل bitcode في ExportOptions |

---

## ملفات المستودع

| ملف | الغرض |
|-----|--------|
| `ios/Podfile` | CocoaPods + iOS 13 |
| `ios/ExportOptions.plist` | تصدير App Store Connect |
| `scripts/build_ios_release.sh` | بناء IPA بنقرة على Mac |
| `ios/Runner/Info.plist` | الاسم، الاتجاهات، التشفير |
