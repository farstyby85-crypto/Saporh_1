#!/usr/bin/env bash
# Serves the built web preview (run build_preview.sh first).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${PREVIEW_PORT:=4173}"

WEB_DIR="$ROOT/build/web"
if [[ ! -f "$WEB_DIR/index.html" ]]; then
  echo "No web build found — running ./scripts/build_preview.sh ..."
  "$ROOT/scripts/build_preview.sh"
fi

echo "Serving preview at http://127.0.0.1:$PREVIEW_PORT"
echo "Banner: نسخة تجريبية للمعاينة"
cd "$WEB_DIR"
exec python3 -m http.server "$PREVIEW_PORT" --bind 0.0.0.0
