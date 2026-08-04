# التحقق من RLS الحي — سبوره

**التاريخ:** 2026-08-04  
**المشروع:** `rpcdbplmlfryajoonyzb`  
**المرجع:** `supabase/setup_all.sql`

## النتيجة

| الحكم | التفاصيل |
|--------|-----------|
| ✅ RLS الحي متوافق مع `setup_all.sql` (مسار anon) | قراءة عامة مسموحة · كتابة anon مرفوضة بـ RLS |
| ⚠️ اختبار JWT الكامل | لم يكتمل هنا لأن **Confirm email = ON** (لا يصدر `access_token` قبل التأكيد) |

## فحوصات REST المنفَّذة (anon / publishable key)

| الفحص | النتيجة المتوقعة لـ `setup_all.sql` | النتيجة الحية |
|-------|--------------------------------------|----------------|
| `GET` الجداول الستة | 200 | ✅ 200 |
| `POST /posts` بدون JWT مستخدم | رفض RLS | ✅ `401` / `42501` new row violates RLS |
| `POST /courses` بدون JWT | رفض (لا سياسة كتابة للكتالوج) | ✅ `401` / `42501` |
| `PATCH/DELETE` كـ anon | لا صفوف متأثرة / لا تجاوز ملكية | ✅ جسم فارغ (0 صفوف) |

هذا ينفي وجود سياسات تجريبية قديمة من نوع `FOR ALL USING (true)` على الكتابة؛ وإلا لنجح `INSERT` من المفتاح العام.

## لماذا لم نُعد تشغيل SQL من الوكيل؟

تطبيق `setup_all.sql` يحتاج **SQL Editor** أو اتصال قاعدة / `service_role`.  
الوكيل يملك المفتاح العام فقط (`anon` / publishable) — وهذا مقصود أمنياً.

## إن أردت إعادة تطبيق الملف يدوياً (آمن / idempotent)

1. افتح: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/sql/new  
2. الصق محتوى `supabase/setup_all.sql`  
   (نسخة: `/opt/cursor/artifacts/sabora-supabase-setup_all.sql`)  
3. **Run**

## اختبار ملكية `auth.uid()` (اختياري عندك)

عطّل Confirm email مؤقتاً للتجربة، أو أكّد بريداً، ثم:

```bash
# بعد الحصول على access_token لمستخدم حقيقي:
# INSERT بمنشور owner_id = auth.uid()  → يجب أن ينجح
# INSERT بـ owner_id عشوائي              → يجب أن يُرفض RLS
```

سكربت مساعد: `scripts/verify_rls_live.sh`
