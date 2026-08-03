# سبوره (Saboora)

سبوره: مجتمع تعليمي تفاعلي للتعلّم والنقاش ومتابعة مسارك الدراسي بسهولة.

منصة تعليمية تفاعلية مبنية بـ **Flutter** — نفس التطبيق يعمل على **Android** و**iPhone**.

## لقطات الشاشة

| البداية | الرئيسية | الدورات |
|:---:|:---:|:---:|
| ![البداية](docs/screenshots/01-onboarding.png) | ![الرئيسية](docs/screenshots/02-home.png) | ![الدورات](docs/screenshots/03-courses.png) |

| تفاصيل دورة | النقاشات | حسابي |
|:---:|:---:|:---:|
| ![تفاصيل دورة](docs/screenshots/04-course-detail.png) | ![النقاشات](docs/screenshots/05-discussions.png) | ![حسابي](docs/screenshots/06-profile.png) |

## المنصات

| المنصة | الحد الأدنى | البناء |
|--------|-------------|--------|
| Android | API 23 (Android 6) | `flutter build apk --release` |
| iPhone / iPad | iOS 13+ | `flutter build ios --release` ثم أرشفة من Xcode أو `flutter build ipa` |

```bash
flutter pub get
flutter run                 # جهاز أو محاكي متصل
flutter build apk --release # ملف Android
flutter build ipa           # يحتاج macOS + Xcode + حساب Apple
```

## قواعد البيانات والمزامنة

| الطبقة | التقنية | الدور |
|--------|---------|------|
| محلية | **SQLite** (`sqflite`) | عمل دون اتصال، سرعة عالية |
| سحابية | **PostgreSQL عبر Supabase** | مزامنة متعددة الأجهزة |

### إعداد Supabase

1. أنشئ مشروعاً على [supabase.com](https://supabase.com)
2. نفّذ ملف المخطط: `supabase/migrations/001_sabora_schema.sql` من SQL Editor
3. انسخ Project URL و anon key إلى `.env`:

```bash
cp .env.example .env
# عدّل القيم داخل .env
```

أو شغّل مباشرة:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
```

4. من شاشة **حسابي** اضغط **مزامنة الآن** لرفع/سحب البيانات بين SQLite و PostgreSQL.

### الجداول

`members`, `courses`, `lessons`, `posts`, `discussions`, `discussion_replies`

## المزايا

- واجهة عربية RTL متكيّفة مع الآيفون والأندرويد
- دورات ونقاشات ومجتمع محفوظة محلياً
- مزامنة ثنائية الاتجاه مع Supabase عند توفر المفاتيح
- هواتف: شريط تنقل سفلي · أجهزة لوحية: شريط جانبي

## الخصوصية والدعم

- شاشة **سياسة الخصوصية** داخل التطبيق (من الحساب أو شاشة البداية)
- زر **مراسلة على سناب شات** لطلبات الخصوصية والدعم
- اسم حساب سناب: `fmd268267` (يمكن تغييره عبر `SNAPCHAT_USERNAME`)

```bash
flutter analyze
flutter test
```

## وصف المتاجر

سبوره: مجتمع تعليمي تفاعلي للتعلّم والنقاش ومتابعة مسارك الدراسي بسهولة.
