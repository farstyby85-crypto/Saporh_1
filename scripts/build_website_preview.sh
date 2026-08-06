#!/usr/bin/env bash
# بناء نسخة تجريبية كاملة من الموقع (هبوط + /app/ بوضع PREVIEW_MODE)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

export PREVIEW_MODE=true
./scripts/build_website.sh

ART="/opt/cursor/artifacts/website-preview-1.0.5+6"
mkdir -p "$ART"
rm -rf "$ART/public"
cp -a "$ROOT/public" "$ART/public"

cat > "$ART/README.txt" <<EOF
سبوره — نسخة تجريبية للموقع
============================
الإصدار: 1.0.5+6
المحتوى: نسخة من مجلد public/ (هبوط + /app/ + تنزيلات اختيارية)

تشغيل محلي:
  ./scripts/serve_website.sh
  افتح: http://127.0.0.1:8080/

ملاحظات:
- شريط «نسخة تجريبية للمعاينة» ظاهر في الصفحة والتطبيق
- ليست للإنتاج / المتاجر
EOF

echo "==> Preview site copied to $ART/public"
echo "    Serve: ./scripts/serve_website.sh"
