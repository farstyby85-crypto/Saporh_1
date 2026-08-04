# إصلاحات فورية بعد الفحص الشامل — 2026-08-04

## ما تم تنفيذه في الكود

| البند | التغيير |
|-------|---------|
| Android R8/minify | `isMinifyEnabled` + `proguard-rules.pro` |
| CrashReporter | حفظ أخطاء Release محلياً مع تنقيح الأسرار |
| تقدّم الدورات/الدروس | جداول `user_course_progress` / `user_lesson_progress` + مزامنة |
| الإعجابات | جدول `post_likes` + منع التكرار + مزامنة |
| خطوط Cairo | مضمّنة offline — إزالة `google_fonts` |
| Offline init | `_online = false` حتى أول فحص |
| مسح كلمة المرور | بعد نجاح Auth |
| قراءات DB | تحويلات آمنة بدون `!` قاسية |
| SQL | `004_user_progress_and_likes.sql` + دمج في `setup_all.sql` |

## مطلوب منك على Supabase (مرة واحدة)

نفّذ في SQL Editor محتوى:

`supabase/migrations/004_user_progress_and_likes.sql`

أو أعد تشغيل `supabase/setup_all.sql` (idempotent قدر الإمكان).

## Critical متبقٍ (تشغيلي)

مفتاح التوقيع في تاريخ Git العام — دوّر upload key عبر Play App Signing (انظر `android/signing/README.md`).
