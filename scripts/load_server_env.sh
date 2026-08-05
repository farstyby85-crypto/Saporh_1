#!/usr/bin/env bash
# تحميل أسرار الخادم من .env.server (أو مسار مخصّص) إلى بيئة الصدفة الحالية.
#
# الاستخدام:
#   source scripts/load_server_env.sh
#   source scripts/load_server_env.sh /path/to/.env.server
#
# يجب استدعاؤه بـ source (أو .) وليس كسكربت مستقل حتى تبقى المتغيرات في الجلسة.
# لا يطبع قيم الأسرار.

_LOAD_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
_ENV_FILE="${1:-${SERVER_ENV_FILE:-$_LOAD_ROOT/.env.server}}"

_saboora_is_sourced() {
  [[ "${BASH_SOURCE[0]}" != "${0}" ]]
}

if ! _saboora_is_sourced; then
  echo "خطأ: استدعِ الملف عبر: source scripts/load_server_env.sh" >&2
  echo "حتى تُحمَّل المتغيرات في جلستك الحالية." >&2
  exit 1
fi

if [[ ! -f "$_ENV_FILE" ]]; then
  echo "تحذير: ملف أسرار الخادم غير موجود: $_ENV_FILE" >&2
  echo "أنشئه: cp .env.server.example .env.server ثم املأ القيم." >&2
  unset _LOAD_ROOT _ENV_FILE
  unset -f _saboora_is_sourced
  return 1
fi

# رفض المسارات الخطرة إن وُجدت بالخطأ تحت أصول العميل
case "$_ENV_FILE" in
  */public/*|*/web/*|*/assets/*)
    echo "خطأ: لا يُسمح بتحميل أسرار من مجلد عميل/عام: $_ENV_FILE" >&2
    unset _LOAD_ROOT _ENV_FILE
    unset -f _saboora_is_sourced
    return 1
    ;;
esac

_loaded=0
while IFS= read -r line || [[ -n "$line" ]]; do
  # تجاهل التعليقات والأسطر الفارغة
  [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
  if [[ "$line" =~ ^[[:space:]]*export[[:space:]]+ ]]; then
    line="${line#*export }"
    line="${line#"${line%%[![:space:]]*}"}"
  fi
  if [[ "$line" =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
    key="${BASH_REMATCH[1]}"
    val="${BASH_REMATCH[2]}"
    if [[ "$val" =~ ^\"(.*)\"$ ]] || [[ "$val" =~ ^\'(.*)\'$ ]]; then
      val="${BASH_REMATCH[1]}"
    fi
    # لا تستبدل متغيراً مُمرَّراً مسبقاً من CI / البيئة
    if [[ -z "${!key:-}" ]]; then
      export "$key=$val"
    fi
    _loaded=$((_loaded + 1))
  fi
done < "$_ENV_FILE"

# تحقق سريع: لا تستخدم قيم القالب الفارغة كأسرار حقيقية
if [[ "${SUPABASE_SERVICE_ROLE_KEY:-}" == "YOUR_SUPABASE_SERVICE_ROLE_KEY" ]]; then
  unset SUPABASE_SERVICE_ROLE_KEY
fi
if [[ "${DATABASE_URL:-}" == *"YOUR-PASSWORD"* ]] || [[ "${DATABASE_URL:-}" == *"YOUR_PASSWORD"* ]]; then
  unset DATABASE_URL
fi

echo "تم تحميل $_loaded متغيراً من: $_ENV_FILE" >&2
if [[ -n "${SUPABASE_SERVICE_ROLE_KEY:-}" ]]; then
  echo "  SUPABASE_SERVICE_ROLE_KEY: مُعدّ (${#SUPABASE_SERVICE_ROLE_KEY} حرفاً)" >&2
else
  echo "  SUPABASE_SERVICE_ROLE_KEY: غير مُعدّ" >&2
fi
if [[ -n "${DATABASE_URL:-}" ]]; then
  _safe_db="$(printf '%s' "$DATABASE_URL" | sed -E 's#(postgresql://[^:]+:)[^@]+@#\1***@#')"
  echo "  DATABASE_URL: $_safe_db" >&2
else
  echo "  DATABASE_URL: غير مُعدّ" >&2
fi

unset _LOAD_ROOT _ENV_FILE _loaded _safe_db line key val
unset -f _saboora_is_sourced
return 0
