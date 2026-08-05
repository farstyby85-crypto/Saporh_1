#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/android_env.sh" 2>/dev/null || true
# shellcheck disable=SC1091
source "$ROOT/scripts/dart_defines.sh"

cd "$ROOT"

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
  "${SABORA_DART_DEFINES[@]}"
flutter build apk --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR" \
  "${SABORA_DART_DEFINES[@]}"

echo "AAB: $ROOT/build/app/outputs/bundle/release/app-release.aab"
echo "APK: $ROOT/build/app/outputs/flutter-apk/app-release.apk"
echo "Symbols (keep private): $SYMBOLS_DIR"
