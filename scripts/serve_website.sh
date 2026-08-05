#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-8080}"
cd "$ROOT/public"
echo "Serving سبوره website at http://127.0.0.1:${PORT}/"
echo "  App:  http://127.0.0.1:${PORT}/app/"
echo "  APK:  http://127.0.0.1:${PORT}/downloads/sabora.apk"
echo "  IPA:  http://127.0.0.1:${PORT}/downloads/sabora.ipa"
echo "  iOS:  http://127.0.0.1:${PORT}/ios-install.html"
exec python3 -m http.server "$PORT" --bind 127.0.0.1
