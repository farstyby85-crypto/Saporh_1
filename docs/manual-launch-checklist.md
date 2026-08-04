# خطوات الإكمال اليدوي — سبوره

هذه الخطوات **لا يمكن تنفيذها من الوكيل** بدون صلاحيات حسابك. نفّذها بالترتيب.

## 1) لصق anon public في `.env.local`

1. افتح: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/settings/api  
2. انسخ **anon** `public`  
3. في جذر المشروع عدّل `.env.local`:

```env
SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co
SUPABASE_ANON_KEY=الصق_المفتاح_هنا
```

4. أعد بناء Android:

```bash
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=المفتاح
```

> أرسل المفتاح هنا إذا أردت أن يكمل الوكيل الربط والبناء نيابةً عنك.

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

## 4) تفعيل GitHub Pages

الـ API يعيد 403 من توكن الوكيل — يجب التفعيل يدوياً:

1. https://github.com/farstyby85-crypto/Saporh_1/settings/pages  
2. Source → **GitHub Actions** → Save  
3. Actions → **Deploy legal pages** → Run workflow  

بعد النجاح:
- https://farstyby85-crypto.github.io/Saporh_1/privacy/  
- https://farstyby85-crypto.github.io/Saporh_1/terms/  

بديل يعمل الآن (مستخدم في التطبيق):
- https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html  

## 5) App Store (يحتاج Mac + Xcode)

1. افتح `ios/Runner.xcworkspace` على Mac  
2. Signing & Capabilities → اختر **Team**  
3. Bundle ID: `com.sabora.sabora`  
4. Product → Archive → Distribute App  
5. ارفع إلى App Store Connect  

```bash
flutter build ipa --release \
  --dart-define=SUPABASE_URL=https://rpcdbplmlfryajoonyzb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=المفتاح
```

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
