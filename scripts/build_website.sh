#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> Building Flutter web → public/app"
flutter build web --release --base-href /app/ --dart-define=PREVIEW_MODE=false
rm -rf public/app
mkdir -p public/app
cp -a build/web/. public/app/

APK_SRC="${APK_SRC:-}"
if [[ -z "$APK_SRC" ]]; then
  for candidate in \
    build/app/outputs/flutter-apk/app-release.apk \
    /opt/cursor/artifacts/android-release/audit-fixes-1.0.5+6/sabora-1.0.5+6-audit-fixes.apk \
    /opt/cursor/artifacts/android-release/final-1.0.5+6/sabora-1.0.5+6-final-release.apk
  do
    if [[ -f "$candidate" ]]; then
      APK_SRC="$candidate"
      break
    fi
  done
fi

mkdir -p public/downloads
if [[ -n "${APK_SRC}" && -f "$APK_SRC" ]]; then
  cp -f "$APK_SRC" public/downloads/sabora.apk
  echo "==> APK → public/downloads/sabora.apk ($(du -h public/downloads/sabora.apk | cut -f1))"
else
  echo "!! No APK found. Place release APK at public/downloads/sabora.apk"
fi

IPA_SRC="${IPA_SRC:-}"
if [[ -z "$IPA_SRC" ]]; then
  for candidate in \
    build/ios/ipa/*.ipa \
    /opt/cursor/artifacts/ios-release/*.ipa
  do
    # glob may stay literal when empty
    for f in $candidate; do
      if [[ -f "$f" ]]; then
        IPA_SRC="$f"
        break 2
      fi
    done
  done
fi

if [[ -n "${IPA_SRC}" && -f "$IPA_SRC" ]]; then
  cp -f "$IPA_SRC" public/downloads/sabora.ipa
  echo "==> IPA → public/downloads/sabora.ipa ($(du -h public/downloads/sabora.ipa | cut -f1))"
else
  echo "!! No IPA found yet. On Mac: build then copy to public/downloads/sabora.ipa"
  echo "   Users can still install via /ios-install.html (Safari home screen)."
fi

echo "==> Website ready in public/"
echo "    Landing:  public/index.html"
echo "    Web app:  public/app/"
echo "    APK:      public/downloads/sabora.apk"
echo "    IPA:      public/downloads/sabora.ipa"
echo "    iOS help: public/ios-install.html"
