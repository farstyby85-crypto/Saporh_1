#!/usr/bin/env bash
# تطبيق مخطط سبوره على مشروع Supabase البعيد
# الاستخدام:
#   1) مفاتيح العميل العامة في .env.local (SUPABASE_ANON_KEY) — للتطبيق فقط
#   2) أسرار الخادم في .env.server (DATABASE_URL / SERVICE_ROLE) — لهذا السكربت
#   3) افتح SQL Editor والصق supabase/setup_all.sql
#   أو:
#        source scripts/load_server_env.sh
#        ./scripts/apply_supabase.sh
#   أو مرّر مباشرة:
#        DATABASE_URL='postgresql://...' ./scripts/apply_supabase.sh

set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SQL="$ROOT/supabase/setup_all.sql"
REF="rpcdbplmlfryajoonyzb"

# حمّل .env.server إن وُجد ولم يكن DATABASE_URL مُعدّاً مسبقاً
if [[ -z "${DATABASE_URL:-}" && -f "$ROOT/.env.server" ]]; then
  # shellcheck disable=SC1091
  source "$ROOT/scripts/load_server_env.sh" "$ROOT/.env.server" || true
fi

echo "مشروع Supabase: $REF"
echo "SQL: $SQL"
echo
echo "افتح و نفّذ الملف كاملاً من SQL Editor:"
echo "https://supabase.com/dashboard/project/$REF/sql/new"
echo
echo "أسرار الخادم → انظر docs/server-env.md و .env.server.example"
echo

if [[ -n "${DATABASE_URL:-}" ]]; then
  if command -v psql >/dev/null 2>&1; then
    echo "تطبيق عبر psql (DATABASE_URL من البيئة / .env.server)..."
    psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f "$SQL"
    echo "تم تطبيق المخطط."
  else
    echo "psql غير متوفر. ثبّته أو الصق SQL يدوياً في اللوحة."
    exit 1
  fi
else
  echo "لم يُمرَّر DATABASE_URL — استخدم SQL Editor (الرابط أعلاه)."
  echo "للإعداد الآمن: cp .env.server.example .env.server ثم source scripts/load_server_env.sh"
fi
