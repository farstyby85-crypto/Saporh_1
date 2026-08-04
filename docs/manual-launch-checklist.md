# خطوات الإكمال اليدوي — سبوره

هذه الخطوات **لا يمكن تنفيذها من الوكيل** بدون صلاحيات حسابك. نفّذها بالترتيب.

## 0) يوم الإطلاق (مرتّب)

اتبع: [`docs/launch-day-checklist.md`](launch-day-checklist.md)

⚠️ بعد جعل المستودع Private توقّفت روابط jsDelivr للخصوصية/الشروط (404).  
فعّل GitHub Pages أو استضف الصفحات عاماً قبل رفع Play/App Store.

## 1) المفتاح العام (anon / publishable)

- [x] مرفوع إلى Git في `.env.example` و `.env.local.example`
- [x] تم التحقق من REST: الجداول الستة تستجيب `200` بالمفتاح
- [ ] لا ترفع مفتاح `service_role` أبداً

```bash
cp .env.local.example .env.local   # اختياري للتطوير المحلي

flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad
```

## 2) تنفيذ `setup_all.sql`

1. افتح: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/sql/new  
2. الصق محتوى `supabase/setup_all.sql`  
   (أو `/opt/cursor/artifacts/sabora-supabase-setup_all.sql`)  
3. اضغط **Run**

الملف الواحد ينشئ الجداول + PK/FK + RLS (`auth.uid`) + Realtime، ويمكن إعادة تشغيله بأمان.

## 3) تفعيل Email Auth

1. افتح: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/auth/providers  
2. فعّل **Email**  
3. (اختياري) عطّل Confirm email أثناء التجربة لتسجيل دخول فوري

## 4) الروابط القانونية العامة ✅

المستودع **عام**؛ jsDelivr يعمل (HTTPS 200):

- سياسة الخصوصية: https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html  
- شروط الاستخدام: https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html  

الصقها في Play Console و App Store Connect. التفاصيل: [`docs/legal-public-urls.md`](legal-public-urls.md)

اختياري — تفعيل GitHub Pages مرآة:
1. https://github.com/farstyby85-crypto/Saporh_1/settings/pages → Source → **GitHub Actions**  
2. Actions → **Deploy legal pages** → Run workflow

## 5) App Store — بناء IPA على Mac

دليل كامل: [`docs/ios-app-store-release.md`](ios-app-store-release.md)

```bash
# على Mac فقط:
open ios/Runner.xcworkspace   # Signing → Team → com.sabora.sabora
DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh
open -a Transporter build/ios/ipa/*.ipa
```

> بيئة الوكيل Linux لا تستطيع إنتاج `.ipa` — نفّذ الأوامر أعلاه على Mac.

## 6) لقطات المتجر — جاهزة

تم توليدها في:

| المجلد | الاستخدام |
|--------|-----------|
| `docs/store-screenshots/iphone-6.7/` | App Store 6.7" (1290×2796) |
| `docs/store-screenshots/iphone-6.5/` | App Store 6.5" (1284×2778) |
| `docs/store-screenshots/android-phone/` | Google Play هاتف (1080×1920) |
| `docs/store-screenshots/android-7inch/` | Google Play 7" |

ونسخة في: `/opt/cursor/artifacts/store-screenshots/`

يفضّل لاحقاً استبدالها بلقطات من جهاز حقيقي لنفس الأحجام.
