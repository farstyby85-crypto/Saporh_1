# إعداد ملفات البيئة على الخادم (أسرار آمنة)

هذا الدليل يفصل بين **مفاتيح العميل العامة** و**أسرار الخادم** في مشروع سبوره.

## القاعدة الذهبية

| الملف | المحتوى | أين يُستخدم | يُرفع لـ Git؟ |
|-------|---------|-------------|----------------|
| `.env.example` / `.env.local.example` | `SUPABASE_URL` + `SUPABASE_ANON_KEY` (publishable) | تطبيق Flutter | نعم (قالب) |
| `.env` / `.env.local` | نفس المفاتيح العامة للتطوير المحلي | Flutter محلياً | **لا** |
| `.env.server.example` | أسماء متغيرات الأسرار فقط | توثيق | نعم (قالب) |
| `.env.server` | `SUPABASE_SERVICE_ROLE_KEY` + `DATABASE_URL` + أسرار أخرى | خادم / CI / سكربتات | **لا أبداً** |

`service_role` يتجاوز RLS ويمنح صلاحية كاملة على قاعدة البيانات.  
**لا تضعه في تطبيق الجوال أو الويب أو مجلد `public/`.**

## إعداد سريع على الخادم

```bash
# 1) من جذر المستودع
cp .env.server.example .env.server

# 2) املأ القيم من لوحة Supabase:
#    - service_role: Project Settings → API
#    - DATABASE_URL: Project Settings → Database → URI
nano .env.server   # أو أي محرر

# 3) قيّد الصلاحيات (مستحسن على Linux)
chmod 600 .env.server

# 4) حمّل الأسرار في الجلسة ثم شغّل سكربت الخادم
source scripts/load_server_env.sh
./scripts/apply_supabase.sh
```

## المتغيرات المعتمدة

### للعميل فقط (عامة)

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY` (publishable / anon)

### للخادم / CI فقط (سرية)

- `SUPABASE_SERVICE_ROLE_KEY` — إدارة إدارية تتجاوز RLS
- `DATABASE_URL` — اتصال Postgres لتطبيق الهجرات عبر `psql`
- `SUPABASE_JWT_SECRET` — اختياري لخادم خلفي مخصّص
- `SENTRY_DSN` / `ADMIN_WEBHOOK_SECRET` — اختياري  
  للعميل: ابنِ بـ `--dart-define=SENTRY_DSN=...` لتفعيل الإرسال عن بُعد عبر `sentry_flutter`

## GitHub Actions / CI

لا ترفع `.env.server`. عرّف أسراراً في المستودع:

**Settings → Secrets and variables → Actions**

| Secret | الاستخدام |
|--------|-----------|
| `SUPABASE_SERVICE_ROLE_KEY` | مهام إدارية |
| `DATABASE_URL` | تطبيق SQL في CI |
| `SUPABASE_URL` | اختياري إن اختلف عن الافتراضي |
| `SUPABASE_ANON_KEY` | فحوصات RLS العامة فقط |

في الـ workflow:

```yaml
env:
  DATABASE_URL: ${{ secrets.DATABASE_URL }}
  SUPABASE_SERVICE_ROLE_KEY: ${{ secrets.SUPABASE_SERVICE_ROLE_KEY }}
```

أو انسخ الأسرار إلى ملف مؤقت أثناء التشغيل فقط:

```bash
cat > .env.server <<EOF
SUPABASE_URL=${{ secrets.SUPABASE_URL }}
SUPABASE_SERVICE_ROLE_KEY=${{ secrets.SUPABASE_SERVICE_ROLE_KEY }}
DATABASE_URL=${{ secrets.DATABASE_URL }}
EOF
chmod 600 .env.server
source scripts/load_server_env.sh
./scripts/apply_supabase.sh
rm -f .env.server
```

## ما الذي يحميه المشروع؟

1. **`.gitignore`** يتجاهل `.env`, `.env.local`, `.env.server`, وكل `.env.*` مع استثناء القوالب `*.example`.
2. **`scripts/load_server_env.sh`** يحمّل الأسرار للصدفة فقط ويرفض المسارات تحت `public/` / `web/` / `assets/`.
3. **تطبيق Flutter** يقرأ المفتاح العام فقط، ويرفض أي مفتاح يبدو `service_role`.
4. **`scripts/check_no_server_secrets.sh`** يفحص عدم تسريب الأسرار لأصول العميل.

```bash
./scripts/check_no_server_secrets.sh
```

## تدوير المفاتيح عند التسريب

1. في Supabase: أعد توليد `service_role` و/أو كلمة مرور قاعدة البيانات.
2. حدّث `.env.server` على الخادم وأسرار GitHub Actions.
3. لا تعِد استخدام المفتاح القديم في أي مكان.
4. راجع سجل Git إن وُجد تسريب تاريخي (`git log -p -- .env.server`).

## ملاحظات Flutter

- `pubspec.yaml` يضمّن فقط `.env.example` و `.env.local.example` (مفاتيح عامة).
- لا تضف `.env.server` إلى `assets`.
- البناء الإنتاجي يمكنه استخدام `--dart-define=SUPABASE_URL=...` و `SUPABASE_ANON_KEY` فقط.
