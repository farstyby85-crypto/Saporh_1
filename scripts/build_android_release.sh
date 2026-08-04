#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/android_env.sh" 2>/dev/null || true

cd "$ROOT"
: "${SUPABASE_URL:=https://rpcdbplmlfryajoonyzb.supabase.co}"
: "${SUPABASE_ANON_KEY:=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"
: "${PRIVACY_POLICY_URL:=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html}"
: "${TERMS_URL:=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html}"

if [[ ! -f android/key.properties ]]; then
  echo "Missing android/key.properties — copy from android/key.properties.example" >&2
  exit 1
fi

flutter pub get
flutter build appbundle --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" \
  --dart-define=TERMS_URL="$TERMS_URL"
flutter build apk --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" \
  --dart-define=TERMS_URL="$TERMS_URL"

echo "AAB: $ROOT/build/app/outputs/bundle/release/app-release.aab"
echo "APK: $ROOT/build/app/outputs/flutter-apk/app-release.apk"
