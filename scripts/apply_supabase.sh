#!/usr/bin/env bash
# تطبيق مخطط سبوره على مشروع Supabase البعيد
# الاستخدام:
#   1) ضع المفتاح العام في .env.local (SUPABASE_ANON_KEY)
#   2) افتح SQL Editor والصق supabase/setup_all.sql
#   أو: DATABASE_URL='postgresql://postgres.[REF]:[PASSWORD]@aws-0-....pooler.supabase.com:6543/postgres' ./scripts/apply_supabase.sh

set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SQL="$ROOT/supabase/setup_all.sql"
REF="rpcdbplmlfryajoonyzb"

echo "مشروع Supabase: $REF"
echo "SQL: $SQL"
echo
echo "افتح و نفّذ الملف كاملاً من SQL Editor:"
echo "https://supabase.com/dashboard/project/$REF/sql/new"
echo

if [[ -n "${DATABASE_URL:-}" ]]; then
  if command -v psql >/dev/null 2>&1; then
    echo "تطبيق عبر psql..."
    psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f "$SQL"
    echo "تم تطبيق المخطط."
  else
    echo "psql غير متوفر. ثبّته أو الصق SQL يدوياً في اللوحة."
    exit 1
  fi
else
  echo "لم يُمرَّر DATABASE_URL — استخدم SQL Editor (الرابط أعلاه)."
fi
