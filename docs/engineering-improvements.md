# تحسينات هندسية بعد فحص المتاجر

تاريخ: 2026-08-04 · الفرع: `cursor/audit-fixes-round2-828d`

| التحسين | التفصيل |
|---------|---------|
| ملكية المحتوى | فصل ملف المستخدم التجريبي `u0` عن حساب JWT؛ لا ادعاء لمحتوى البذرة |
| Reachability | بعد اكتشاف الواجهة، فحص HTTPS حقيقي إلى Supabase REST |
| CrashReporter | نقطة ربط موحّدة للأخطاء (جاهزة لـ Crashlytics/Sentry) |
| حدود الاستعلام | `getEnrolledCourses` / `getLessonsForCourse` مع `limit` |
| واجهة متجاوبة | `pagePadding` على الشاشات المتبقية + ellipsis للأسماء |
| Autofill | تلميحات البريد/كلمة المرور داخل `AutofillGroup` |
| Obfuscation | `--obfuscate --split-debug-info` في سكربتات Android/iOS |
