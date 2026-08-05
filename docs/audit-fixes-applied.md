# إصلاحات تدقيق الويب — مطبّقة

**الفرع:** `cursor/audit-fixes-web-828d`  
**المرجع:** [`comprehensive-web-launch-audit.md`](comprehensive-web-launch-audit.md)

| ID | الحالة | ما تم |
|----|--------|--------|
| W1 | ✅ | بوابة APK في `build_website.sh` (رفض LFS pointer) + workflow يستخدم `lfs: true`؛ **تحميل أندرويد اختياري** (لا يفشل النشر بدون APK) |
| W2 | ✅ | workflow جديد `deploy-website.yml` ينشر `public/` + ملف `public/_headers` |
| W3 | ✅ | CSP عبر `_headers` و`serve_website.py` و meta في HTML |
| O1 | ✅ | فحص اتصال حقيقي على الويب عبر `package:http` |
| A1 | ✅ | جلسة ويب ephemeral (`MemorySessionLocalStorage`) |
| M1 | ✅ | مزامنة تزايدية بـ `updated_at` / `created_at` + `last_sync_at` |
| M3 | ✅ | `IndexedStack` بدل إعادة بناء التبويبات |
| E1 | ✅ | Sentry مفعّل في الكود/البناء؛ يحتاج `SENTRY_DSN` من حسابك (انظر `docs/sentry.md`) |
| R1/R2 | ✅ | overflow: `timeAgo` Flexible + `maxLines` للعناوين |
| V1 | ✅ | RunnerTests → `1.0.5+6` |
| P2 | ✅ | حذف `http` من `LSApplicationQueriesSchemes` |
| C1 | ⚠️ يدوي | توثيق تدوير upload key في `android/signing/README.md` — يحتاج Play Console |

## تفعيل Sentry

```bash
flutter build web --release \
  --dart-define=SENTRY_DSN=https://xxxx@o0.ingest.sentry.io/0
```

## ملاحظة GitHub Pages والرؤوس

GitHub Pages لا يطبّق ملف `_headers` تلقائياً. الرؤوس تعمل على:
- Cloudflare Pages / Netlify (تقرأ `_headers`)
- السيرفر المحلي `serve_website.py`

للإنتاج على Pages فقط: ضع CDN أمامه أو انشر على Cloudflare Pages.
