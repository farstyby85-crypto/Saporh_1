#!/usr/bin/env bash
# Behavioral check that live Supabase RLS matches setup_all.sql (anon path).
set -euo pipefail

URL="${SUPABASE_URL:-https://rpcdbplmlfryajoonyzb.supabase.co}"
KEY="${SUPABASE_ANON_KEY:-sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"

pass=0
fail=0

check() {
  local name="$1" expected="$2" got="$3"
  if [[ "$got" == "$expected" ]]; then
    echo "✅ $name (HTTP $got)"
    pass=$((pass + 1))
  else
    echo "❌ $name — expected HTTP $expected, got $got"
    fail=$((fail + 1))
  fi
}

echo "Probing $URL ..."

for t in members courses lessons posts discussions discussion_replies; do
  code=$(curl -s -o /dev/null -w '%{http_code}' \
    -H "apikey: $KEY" -H "Authorization: Bearer $KEY" \
    "$URL/rest/v1/$t?select=*&limit=1")
  check "SELECT $t" "200" "$code"
done

code=$(curl -s -o /tmp/rls_ins_posts.json -w '%{http_code}' \
  -X POST "$URL/rest/v1/posts" \
  -H "apikey: $KEY" -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d '{"id":"rls_probe_fail","author_id":"u0","content":"x","time_ago":"","likes":0,"comments":0,"tag":"","created_at":0}')
# PostgREST may return 401 or 403 for RLS violations
if [[ "$code" == "401" || "$code" == "403" ]]; then
  echo "✅ INSERT posts as anon rejected (HTTP $code)"
  pass=$((pass + 1))
else
  echo "❌ INSERT posts as anon — expected 401/403, got $code $(head -c 160 /tmp/rls_ins_posts.json)"
  fail=$((fail + 1))
fi

code=$(curl -s -o /tmp/rls_ins_courses.json -w '%{http_code}' \
  -X POST "$URL/rest/v1/courses" \
  -H "apikey: $KEY" -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d '{"id":"rls_course_fail","title":"x","subtitle":"x","category":"x","instructor":"x"}')
if [[ "$code" == "401" || "$code" == "403" ]]; then
  echo "✅ INSERT courses as anon rejected (HTTP $code)"
  pass=$((pass + 1))
else
  echo "❌ INSERT courses as anon — expected 401/403, got $code"
  fail=$((fail + 1))
fi

range=$(curl -s -D - -o /tmp/rls_patch.json -X PATCH \
  "$URL/rest/v1/posts?id=eq.rls_probe_fail" \
  -H "apikey: $KEY" -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation,count=exact" \
  -d '{"likes":1}' | awk 'tolower($1)=="content-range:"{print $2}' | tr -d '\r')
if [[ "$range" == "*/0" ]]; then
  echo "✅ UPDATE posts as anon affects 0 rows (Content-Range $range)"
  pass=$((pass + 1))
else
  echo "❌ UPDATE posts as anon — unexpected Content-Range '$range'"
  fail=$((fail + 1))
fi

echo
echo "Passed: $pass  Failed: $fail"
if [[ "$fail" -gt 0 ]]; then
  echo "Live RLS does NOT match expected setup_all.sql posture. Re-run supabase/setup_all.sql in the SQL Editor."
  exit 1
fi
echo "Live RLS anon posture matches setup_all.sql."
