#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-8080}"
BIND="${BIND:-127.0.0.1}"
exec python3 "$ROOT/scripts/serve_website.py" --port "$PORT" --bind "$BIND"
