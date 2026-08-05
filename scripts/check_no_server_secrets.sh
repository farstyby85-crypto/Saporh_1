#!/usr/bin/env bash
# يتحقق أن أسرار الخادم لم تتسرّب إلى أصول العميل أو المجلد العام.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

echo "فحص تسريب أسرار الخادم..."

# 1) ملفات أسرار حقيقية يجب ألا تكون متتبَّعة في Git
for f in .env.server .env .env.local server/.env; do
  if git -C "$ROOT" ls-files --error-unmatch "$f" >/dev/null 2>&1; then
    echo "❌ ملف سرّي متتبَّع في Git: $f"
    fail=1
  fi
done

# 2) لا تُدرَج ملفات .env.server في أصول Flutter
if grep -qE '\.env\.server|SERVER_ENV' "$ROOT/pubspec.yaml" 2>/dev/null; then
  echo "❌ pubspec.yaml يشير إلى ملف أسرار خادم — أزلها من assets"
  fail=1
fi

# 3) ابحث عن أنماط خطرة في مسارات العميل/العام (تجاهل الأمثلة والوثائق)
search_paths=()
for d in lib web public assets; do
  [[ -d "$ROOT/$d" ]] && search_paths+=("$ROOT/$d")
done

if ((${#search_paths[@]} > 0)); then
  if rg -n --hidden \
    -g '!**/*.md' \
    -g '!**/*.example' \
    -e 'SUPABASE_SERVICE_ROLE_KEY\s*=\s*["'\'']?[A-Za-z0-9._-]{20,}' \
    -e 'service_role["'\'']?\s*:\s*["'\'']?[A-Za-z0-9._-]{20,}' \
    -e 'postgresql://[^:]+:[^@]+@' \
    "${search_paths[@]}" 2>/dev/null; then
    echo "❌ وُجدت أنماط أسرار محتملة تحت lib/web/public/assets"
    fail=1
  fi
fi

# 4) تأكد أن قوالب العميل لا تذكر قيمة service_role حقيقية
for f in .env.example .env.local.example; do
  if [[ -f "$ROOT/$f" ]] && grep -qiE 'service_role|DATABASE_URL|JWT_SECRET' "$ROOT/$f"; then
    # السماح بتحذير نصّي فقط ("لا تضع service_role")
    if grep -qiE '^(SUPABASE_SERVICE_ROLE_KEY|DATABASE_URL|SUPABASE_JWT_SECRET)=' "$ROOT/$f"; then
      echo "❌ $f يحتوي مفاتيح خادم — انقلها إلى .env.server.example"
      fail=1
    fi
  fi
done

if [[ "$fail" -ne 0 ]]; then
  echo "فشل فحص الأسرار."
  exit 1
fi

echo "✅ لا تسريب ظاهر لأسرار الخادم في أصول العميل."
