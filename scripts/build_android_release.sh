#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/android_env.sh" 2>/dev/null || true

cd "$ROOT"
: "${SUPABASE_URL:=https://rpcdbplmlfryajoonyzb.supabase.co}"
: "${SUPABASE_ANON_KEY:=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"
: "${PRIVACY_POLICY_URL:=https://telegra.ph/Saboora-Privacy-Policy-08-04}"
: "${TERMS_URL:=https://telegra.ph/Saboora-Terms-of-Service-08-04}"

if [[ ! -f android/key.properties ]]; then
  echo "Missing android/key.properties — copy from android/key.properties.example" >&2
  exit 1
fi

SYMBOLS_DIR="$ROOT/build/app/outputs/symbols"
mkdir -p "$SYMBOLS_DIR"

flutter pub get
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR" \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" \
  --dart-define=TERMS_URL="$TERMS_URL"
flutter build apk --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR" \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" \
  --dart-define=TERMS_URL="$TERMS_URL"

echo "AAB: $ROOT/build/app/outputs/bundle/release/app-release.aab"
echo "APK: $ROOT/build/app/outputs/flutter-apk/app-release.apk"
echo "Symbols (keep private): $SYMBOLS_DIR"
