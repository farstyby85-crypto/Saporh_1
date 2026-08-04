#!/usr/bin/env bash
# Builds a clearly labeled preview/trial package (not for store production).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

: "${SUPABASE_URL:=https://rpcdbplmlfryajoonyzb.supabase.co}"
: "${SUPABASE_ANON_KEY:=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"
: "${PRIVACY_POLICY_URL:=https://telegra.ph/Saboora-Privacy-Policy-08-04}"
: "${TERMS_URL:=https://telegra.ph/Saboora-Terms-of-Service-08-04}"
: "${PREVIEW_PORT:=4173}"

DEFINES=(
  --dart-define=PREVIEW_MODE=true
  --dart-define=SUPABASE_URL="$SUPABASE_URL"
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL"
  --dart-define=TERMS_URL="$TERMS_URL"
)

echo "==> flutter pub get"
flutter pub get

echo "==> flutter build web (preview)"
flutter build web --release "${DEFINES[@]}"

OUT_WEB="$ROOT/build/web"
ART="/opt/cursor/artifacts/preview-1.0.5+6"
mkdir -p "$ART"
rm -rf "$ART/web"
cp -a "$OUT_WEB" "$ART/web"

# Optional Android preview APK when signing is available locally.
if [[ -f android/key.properties ]]; then
  # shellcheck disable=SC1091
  source "$ROOT/scripts/android_env.sh" 2>/dev/null || true
  echo "==> flutter build apk (preview)"
  flutter build apk --release "${DEFINES[@]}"
  cp -f "$ROOT/build/app/outputs/flutter-apk/app-release.apk" \
    "$ART/sabora-1.0.5+6-preview.apk"
fi

cat > "$ART/README.txt" <<EOF
سبوره — نسخة تجريبية للمعاينة
===============================
الإصدار: 1.0.5+6 · PREVIEW_MODE=true
Bundle ID: com.sabora.sabora

معاينة الويب:
  cd $ART/web && python3 -m http.server $PREVIEW_PORT
  ثم افتح: http://127.0.0.1:$PREVIEW_PORT

أو من جذر المشروع:
  ./scripts/serve_preview.sh

APK (إن وُجد): $ART/sabora-1.0.5+6-preview.apk
EOF

echo "Preview web: $ART/web"
[[ -f "$ART/sabora-1.0.5+6-preview.apk" ]] && echo "Preview APK: $ART/sabora-1.0.5+6-preview.apk"
echo "Done."
