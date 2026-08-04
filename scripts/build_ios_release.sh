#!/usr/bin/env bash
# Build Saboora IPA for App Store (requires macOS + Xcode + CocoaPods).
# Usage:
#   ./scripts/build_ios_release.sh
#   DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "بناء IPA يحتاج macOS + Xcode. هذه البيئة: $(uname -s)" >&2
  echo "على Mac نفّذ هذا السكربت، أو:" >&2
  echo "  flutter build ipa --release --export-options-plist=ios/ExportOptions.plist \\" >&2
  echo "    --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=..." >&2
  exit 1
fi

command -v flutter >/dev/null || { echo "flutter غير موجود في PATH" >&2; exit 1; }
command -v pod >/dev/null || { echo "ثبّت CocoaPods: sudo gem install cocoapods" >&2; exit 1; }
command -v xcodebuild >/dev/null || { echo "ثبّت Xcode من App Store" >&2; exit 1; }

: "${SUPABASE_URL:=https://rpcdbplmlfryajoonyzb.supabase.co}"
: "${SUPABASE_ANON_KEY:=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"
: "${PRIVACY_POLICY_URL:=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/privacy/index.html}"
: "${TERMS_URL:=https://cdn.jsdelivr.net/gh/farstyby85-crypto/Saporh_1@main/terms/index.html}"

flutter pub get
(
  cd ios
  pod install --repo-update
)

EXPORT_PLIST="$ROOT/ios/ExportOptions.plist"
BUILD_ARGS=(
  build ipa --release
  --export-options-plist="$EXPORT_PLIST"
  --dart-define=SUPABASE_URL="$SUPABASE_URL"
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL"
  --dart-define=TERMS_URL="$TERMS_URL"
)

if [[ -n "${DEVELOPMENT_TEAM:-}" ]]; then
  BUILD_ARGS+=(--dart-define=unused=0)
  echo "DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM — عيّنه أيضاً في Xcode → Signing & Capabilities"
fi

flutter "${BUILD_ARGS[@]}"

IPA="$(ls -1t build/ios/ipa/*.ipa 2>/dev/null | head -1 || true)"
if [[ -n "$IPA" ]]; then
  echo "IPA: $ROOT/$IPA"
else
  echo "انتهى البناء — راجع build/ios/ipa/"
fi
