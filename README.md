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
| Android | API 23 (Android 6) | `flutter build apk --release` / `flutter build appbundle --release` |
| iPhone / iPad | iOS 13+ | `flutter build ios --release` ثم أرشفة من Xcode أو `flutter build ipa` |

دليل نشر Google Play: [`docs/android-play-release.md`](docs/android-play-release.md)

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
2. نفّذ ملفات المخطط بالترتيب من SQL Editor:
   - `supabase/migrations/001_sabora_schema.sql`
   - `supabase/migrations/002_production_rls.sql`
   - `supabase/migrations/003_auth_uid_rls.sql` (**مطلوب** للمزامنة الكتابية و Realtime مع `auth.uid()`)
3. في Supabase Authentication فعّل Email/Password
### مشروع Supabase الحالي

- **Project ref:** `rpcdbplmlfryajoonyzb`
- **URL:** `https://rpcdbplmlfryajoonyzb.supabase.co`
- **تفعيل القاعدة (مرة واحدة):** افتح [SQL Editor](https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/sql/new) والصق محتوى `supabase/setup_all.sql` ثم **Run** — ملف واحد: جداول + PK/FK + RLS + Realtime (قابل لإعادة التشغيل)
- **المفتاح العام (publishable):** موجود في `.env.example` / `.env.local.example` كـ `SUPABASE_ANON_KEY` (آمن للعميل؛ لا ترفع `service_role`)
- **أسرار الخادم:** `service_role` و `DATABASE_URL` في `.env.server` فقط — انظر [`docs/server-env.md`](docs/server-env.md)
- **Auth:** Authentication → Providers → فعّل Email

```bash
cp .env.local.example .env.local          # مفاتيح العميل العامة
cp .env.server.example .env.server        # أسرار الخادم (محلي/CI فقط — لا تُرفع)
# املأ DATABASE_URL و SUPABASE_SERVICE_ROLE_KEY في .env.server
source scripts/load_server_env.sh
./scripts/apply_supabase.sh              # SQL Editor أو psql عبر DATABASE_URL
./scripts/check_no_server_secrets.sh     # فحص عدم تسريب الأسرار
```
أو شغّل مباشرة:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
```

5. من شاشة **حسابي**: سجّل الدخول ثم **مزامنة الآن** — العميل يرسل JWT تلقائياً مع REST وWebSocket.

### سياسات RLS (مختصر)

| العملية | الشرط |
|---------|--------|
| SELECT | قراءة عامة للكتالوج والمجتمع |
| INSERT / UPDATE / DELETE | `owner_id = auth.uid()` أو `auth_user_id = auth.uid()` |

بدون JWT يُعامل الطلب كـ `anon` وتفشل الكتابة.

### الجداول

`members`, `courses`, `lessons`, `posts`, `discussions`, `discussion_replies`

## المزايا

- واجهة عربية RTL متكيّفة مع الآيفون والأندرويد
- دورات ونقاشات ومجتمع محفوظة محلياً
- مزامنة ثنائية الاتجاه مع Supabase عند تسجيل الدخول (JWT + RLS)
- بث مباشر Realtime للمناقشات والمنشورات بعد المصادقة
- هواتف: شريط تنقل سفلي · أجهزة لوحية: شريط جانبي

## الخصوصية والدعم

الملفات في جذر المستودع: `privacy/index.html` · `terms/index.html` · `index.html`

المستودع **Private** — الروابط العامة للمتاجر (Telegraph):

- **سياسة الخصوصية:** https://telegra.ph/Saboora-Privacy-Policy-08-04
- **الشروط والأحكام:** https://telegra.ph/Saboora-Terms-of-Service-08-04
- التفاصيل: [`docs/legal-public-urls.md`](docs/legal-public-urls.md)
- سناب شات: `Saporh` · `@fmd268267`

## وصف المتاجر

سبوره: مجتمع تعليمي تفاعلي للتعلّم والنقاش ومتابعة مسارك الدراسي بسهولة.

## موقع الويب + تنزيل APK

الموقع الكامل داخل مجلد [`public/`](./public/):

| المسار | الوصف |
|--------|--------|
| [`public/index.html`](./public/index.html) | الصفحة الرئيسية |
| [`public/app/`](./public/app/) | تطبيق سبوره على الويب (Flutter) |
| [`public/downloads/sabora.apk`](./public/downloads/sabora.apk) | **APK أندرويد** |
| [`public/downloads/sabora.ipa`](./public/downloads/sabora.ipa) | **IPA لـ iOS** (بعد بناء Mac) |
| [`public/ios-install.html`](./public/ios-install.html) | دليل تثبيت iPhone |

```bash
./scripts/build_website.sh
./scripts/serve_website.sh
# افتح http://127.0.0.1:8080/
# نزّل http://127.0.0.1:8080/downloads/sabora.apk
```

