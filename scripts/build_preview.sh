#!/usr/bin/env bash
# Builds a clearly labeled preview/trial package (not for store production).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# shellcheck disable=SC1091
source "$ROOT/scripts/dart_defines.sh"

: "${PREVIEW_PORT:=4173}"

DEFINES=(
  --dart-define=PREVIEW_MODE=true
  "${SABORA_DART_DEFINES[@]}"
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
الإصدار: 1.0.5+6
المنفذ المحلي المقترح: $PREVIEW_PORT
Sentry: ${SENTRY_DSN:+مفعّل}${SENTRY_DSN:-غير مفعّل}
EOF

echo "==> Preview artifacts in $ART"
