#!/usr/bin/env bash
# Build Saboora IPA for App Store — MUST run on macOS + Xcode.
#
# Usage:
#   ./scripts/build_ios_release.sh
#   DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh
#
# Prerequisites on Mac:
#   1) Xcode (App Store) + open once to accept license
#   2) sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
#   3) Flutter in PATH  (flutter doctor)
#   4) CocoaPods         (sudo gem install cocoapods)
#   5) Apple ID signed in to Xcode → Settings → Accounts
#   6) Bundle ID com.sabora.sabora available for your Team
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

red() { printf '\033[31m%s\033[0m\n' "$*" >&2; }
ok()  { printf '\033[32m%s\033[0m\n' "$*"; }

if [[ "$(uname -s)" != "Darwin" ]]; then
  red "══════════════════════════════════════════════════"
  red " بناء IPA غير متاح على $(uname -s)"
  red " هذا السكربت يعمل فقط على Mac + Xcode"
  red "══════════════════════════════════════════════════"
  cat >&2 <<'EOF'

على جهاز Mac:

  1) انسخ المشروع:
       git clone https://github.com/farstyby85-crypto/Saporh_1.git
       cd Saporh_1

  2) المتطلبات:
       # Flutter: https://docs.flutter.dev/get-started/install/macos
       sudo gem install cocoapods
       sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
       sudo xcodebuild -license accept

  3) افتح Xcode مرة → Settings → Accounts → أضف Apple ID (Developer)

  4) البناء (مع Team ID من حساب المطوّر):
       DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh

     أو بدون المتغير بعد اختيار Team يدوياً في:
       open ios/Runner.xcworkspace
       # Signing & Capabilities → Team → com.sabora.sabora
       ./scripts/build_ios_release.sh

الناتج: build/ios/ipa/*.ipa
ارفعه عبر Transporter إلى App Store Connect.
EOF
  exit 1
fi

command -v flutter >/dev/null || { red "flutter غير موجود في PATH"; exit 1; }
command -v xcodebuild >/dev/null || { red "ثبّت Xcode من App Store"; exit 1; }
command -v pod >/dev/null || { red "ثبّت CocoaPods: sudo gem install cocoapods"; exit 1; }

xcodebuild -version >/dev/null

: "${SUPABASE_URL:=https://rpcdbplmlfryajoonyzb.supabase.co}"
: "${SUPABASE_ANON_KEY:=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"
: "${PRIVACY_POLICY_URL:=https://telegra.ph/Saboora-Privacy-Policy-08-04}"
: "${TERMS_URL:=https://telegra.ph/Saboora-Terms-of-Service-08-04}"

EXPORT_SRC="$ROOT/ios/ExportOptions.plist"
EXPORT_PLIST="$ROOT/ios/ExportOptions.generated.plist"
cp "$EXPORT_SRC" "$EXPORT_PLIST"

PBX="$ROOT/ios/Runner.xcodeproj/project.pbxproj"

inject_team() {
  local team="$1"
  /usr/libexec/PlistBuddy -c "Delete :teamID" "$EXPORT_PLIST" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :teamID string $team" "$EXPORT_PLIST"

  if grep -q "DEVELOPMENT_TEAM" "$PBX"; then
    sed -i '' -E "s/DEVELOPMENT_TEAM = [^;]+;/DEVELOPMENT_TEAM = $team;/g" "$PBX"
  else
    sed -i '' -E "s/(CODE_SIGN_STYLE = Automatic;)/\\1\\n\\t\\t\\t\\tDEVELOPMENT_TEAM = $team;/g" "$PBX"
  fi
  ok "DEVELOPMENT_TEAM=$team مُطبَّق على المشروع وExportOptions"
}

if [[ -n "${DEVELOPMENT_TEAM:-}" ]]; then
  inject_team "$DEVELOPMENT_TEAM"
else
  echo "لم يُمرَّر DEVELOPMENT_TEAM — يعتمد على التوقيع التلقائي في Xcode."
  echo "إن فشل التوقيع: DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh"
fi

ok "==> flutter pub get"
flutter pub get

ok "==> pod install"
(
  cd ios
  pod install --repo-update
)

SYMBOLS_DIR="$ROOT/build/ios/symbols"
mkdir -p "$SYMBOLS_DIR"

ok "==> flutter build ipa --release (obfuscated)"
flutter build ipa --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR" \
  --export-options-plist="$EXPORT_PLIST" \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=PRIVACY_POLICY_URL="$PRIVACY_POLICY_URL" \
  --dart-define=TERMS_URL="$TERMS_URL"

IPA="$(ls -1t build/ios/ipa/*.ipa 2>/dev/null | head -1 || true)"
if [[ -n "$IPA" ]]; then
  ok "════════════════════════════════════"
  ok " IPA جاهز: $ROOT/$IPA"
  ls -lh "$IPA"
  ok " ارفعه عبر Transporter:"
  echo "  open -a Transporter \"$IPA\""
  ok "════════════════════════════════════"
else
  red "لم يُعثر على ملف IPA — راجع أخطاء التوقيع أعلاه."
  red "افتح: open ios/Runner.xcworkspace → Signing & Capabilities → Team"
  exit 1
fi
