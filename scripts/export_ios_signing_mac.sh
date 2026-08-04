#!/usr/bin/env bash
# Helper: prepare / document iOS signing assets on macOS.
# Apple Distribution certificates cannot be created on Linux.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SIGN="$ROOT/ios/signing"
mkdir -p "$SIGN"

red() { printf '\033[31m%s\033[0m\n' "$*" >&2; }
ok()  { printf '\033[32m%s\033[0m\n' "$*"; }

if [[ "$(uname -s)" != "Darwin" ]]; then
  red "══════════════════════════════════════════════════"
  red " تصدير شهادة iOS يعمل فقط على Mac"
  red "══════════════════════════════════════════════════"
  cat >&2 <<'EOF'

على Mac:

  1) حساب Apple Developer فعّال
  2) Xcode → Settings → Accounts → Download Manual Profiles
  3) أنشئ Apple Distribution من:
       https://developer.apple.com/account/resources/certificates/list
  4) Keychain Access → My Certificates → Export → .p12
       احفظه: ios/signing/AppleDistribution.p12
  5) أنشئ Provisioning Profile (App Store) لـ com.sabora.sabora
       احفظه: ios/signing/Saboora_AppStore.mobileprovision
  6) cp ios/signing/team.env.example ios/signing/team.env
       واملأ TEAM_ID + P12_PASSWORD

أو استخدم التوقيع التلقائي بدون تصدير ملفات:
  open ios/Runner.xcworkspace  # اختر Team
  DEVELOPMENT_TEAM=XXXXXXXXXX ./scripts/build_ios_release.sh
EOF
  exit 1
fi

ok "مجلد التوقيع: $SIGN"

# List identities available in Keychain
ok "==> شهادات التوقيع في Keychain:"
security find-identity -v -p codesigning || true

echo
ok "==> ملفات موجودة في ios/signing:"
ls -la "$SIGN" || true

if [[ ! -f "$SIGN/team.env" && -f "$SIGN/team.env.example" ]]; then
  cp "$SIGN/team.env.example" "$SIGN/team.env"
  ok "أُنشئ team.env من المثال — عدّل TEAM_ID"
fi

cat <<EOF

الخطوات المتبقية يدوياً (تتطلب موافقتك في Keychain):

  1) افتح Keychain Access
  2) My Certificates → "Apple Distribution: …"
  3) Right click → Export → احفظ:
       $SIGN/AppleDistribution.p12
  4) من developer.apple.com حمّل Profile App Store إلى:
       $SIGN/Saboora_AppStore.mobileprovision
  5) عدّل: $SIGN/team.env

ثم ارفع إلى Git (المستودع Private):
  git add ios/signing/*.p12 ios/signing/*.mobileprovision ios/signing/team.env
  git commit -m "Add iOS distribution signing assets"
  git push

EOF
