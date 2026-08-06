#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# shellcheck disable=SC1091
source "$ROOT/scripts/dart_defines.sh"

PREVIEW_MODE="${PREVIEW_MODE:-false}"
echo "==> Building Flutter web → public/app (no PWA worker, PREVIEW_MODE=$PREVIEW_MODE)"
flutter build web --release \
  --pwa-strategy=none \
  --dart-define=PREVIEW_MODE="$PREVIEW_MODE" \
  "${SABORA_DART_DEFINES[@]}"

rm -rf public/app
mkdir -p public/app
cp -a build/web/. public/app/

# Ensure dynamic base is present (web/index.html source of truth).
if ! grep -q "Dynamic base" public/app/index.html; then
  echo "!! Warning: public/app/index.html missing dynamic base script"
fi

# Disable any residual service-worker registration in bootstrap.
if [[ -f public/app/flutter_bootstrap.js ]]; then
  python3 - <<'PY'
from pathlib import Path
p = Path("public/app/flutter_bootstrap.js")
text = p.read_text()
if "serviceWorkerSettings" in text:
    import re
    text2 = re.sub(
        r"_flutter\.loader\.load\(\{\s*serviceWorkerSettings:\s*\{[^}]*\}\s*\}\);",
        "_flutter.loader.load({});",
        text,
        count=1,
        flags=re.S,
    )
    if text2 == text:
        text2 = text.replace("serviceWorkerSettings", "serviceWorkerSettings_disabled")
    p.write_text(text2)
    print("==> Service worker registration disabled in flutter_bootstrap.js")
else:
    print("==> Bootstrap already has no service worker settings")
PY
fi

is_real_apk() {
  local f="$1"
  [[ -f "$f" ]] || return 1
  # Reject Git LFS pointer text files.
  if head -c 20 "$f" | grep -q 'version https://git-lfs'; then
    return 1
  fi
  # APK/ZIP magic: PK\x03\x04
  local magic
  magic="$(head -c 2 "$f" | od -An -tx1 | tr -d ' \n')"
  [[ "$magic" == "504b" ]] || return 1
  # Sanity size (> 1 MiB)
  local size
  size="$(wc -c <"$f" | tr -d ' ')"
  [[ "$size" -gt 1048576 ]]
}

APK_SRC="${APK_SRC:-}"
if [[ -z "$APK_SRC" ]]; then
  for candidate in \
    build/app/outputs/flutter-apk/app-release.apk \
    /opt/cursor/artifacts/android-release/audit-fixes-1.0.5+6/sabora-1.0.5+6-audit-fixes.apk \
    /opt/cursor/artifacts/android-release/final-1.0.5+6/sabora-1.0.5+6-final-release.apk \
    public/downloads/sabora.apk
  do
    if is_real_apk "$candidate"; then
      APK_SRC="$candidate"
      break
    fi
  done
fi

mkdir -p public/downloads
# Android APK download is optional for the website. Fail only if REQUIRE_APK=1.
if [[ -n "${APK_SRC}" ]] && is_real_apk "$APK_SRC"; then
  if [[ "$APK_SRC" != "public/downloads/sabora.apk" ]]; then
    cp -f "$APK_SRC" public/downloads/sabora.apk
  fi
  echo "==> APK (optional) → public/downloads/sabora.apk ($(du -h public/downloads/sabora.apk | cut -f1))"
else
  echo "!! Android APK optional — not bundled (site still publishes)."
  echo "   To include: git lfs pull --include='public/downloads/sabora.apk'"
  echo "   Or: APK_SRC=/path/to/app-release.apk ./scripts/build_website.sh"
  if [[ "${REQUIRE_APK:-}" == "1" ]]; then
    echo "ERROR: REQUIRE_APK=1 but no real APK found." >&2
    exit 1
  fi
fi

IPA_SRC="${IPA_SRC:-}"
if [[ -z "$IPA_SRC" ]]; then
  shopt -s nullglob
  candidates=(build/ios/ipa/*.ipa /opt/cursor/artifacts/ios-release/*.ipa)
  shopt -u nullglob
  if ((${#candidates[@]})); then
    IPA_SRC="${candidates[0]}"
  fi
fi

if [[ -n "${IPA_SRC}" && -f "$IPA_SRC" ]]; then
  cp -f "$IPA_SRC" public/downloads/sabora.ipa
  echo "==> IPA → public/downloads/sabora.ipa ($(du -h public/downloads/sabora.ipa | cut -f1))"
else
  echo "!! No IPA found yet. On Mac: build then copy to public/downloads/sabora.ipa"
fi

echo "==> Website ready in public/"
echo "    Serve with: ./scripts/serve_website.sh"
