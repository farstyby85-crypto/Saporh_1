# تفعيل Sentry في سبوره

## ما الذي يفعّله؟

عند ضبط `SENTRY_DSN` يرسل التطبيق أعطال Release إلى لوحة [Sentry](https://sentry.io)
عبر الحزمة `sentry_flutter`. بدونها يبقى التسجيل محلياً فقط.

## خطوات التفعيل (مرة واحدة)

1. أنشئ حساباً ومشروعاً Flutter على https://sentry.io  
2. من **Settings → Client Keys (DSN)** انسخ قيمة DSN  
3. ضعها محلياً (لا ترفعها إلى Git):

```bash
# في .env.local
cp .env.local.example .env.local
# ثم أضف:
# SENTRY_DSN=https://xxxx@o123.ingest.sentry.io/456
```

أو صدّرها في الطرفية / CI:

```bash
export SENTRY_DSN='https://xxxx@o123.ingest.sentry.io/456'
./scripts/build_website.sh
./scripts/build_android_release.sh
```

سكربتات البناء تقرأ `SENTRY_DSN` تلقائياً من البيئة أو `.env.local` / `.env` / `.env.server`
وتمرّرها كـ `--dart-define=SENTRY_DSN=...`.

## التحقق

- في Debug: رسالة `Sentry enabled (DSN length …)` في السجل عند التشغيل  
- في Sentry: Issues يظهر حدث بعد خطأ اختباري في نسخة مبنية بالـ DSN  

## الأمان

- DSN العميل آمن نسبياً للشحن داخل التطبيق (مثل المفتاح العام)  
- لا تضع Auth Token الخاص بـ Sentry في التطبيق أو المستودع  
- لا ترفع `.env.local` إلى Git (مستثنى مسبقاً)
