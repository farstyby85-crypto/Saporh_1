#!/usr/bin/env bash
# Shared --dart-define flags for Saboora release/preview builds.
# Usage: source scripts/dart_defines.sh
# Then: flutter build ... "${SABORA_DART_DEFINES[@]}"

# shellcheck disable=SC2034
: "${SUPABASE_URL:=https://rpcdbplmlfryajoonyzb.supabase.co}"
: "${SUPABASE_ANON_KEY:=sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad}"
: "${PRIVACY_POLICY_URL:=https://telegra.ph/Saboora-Privacy-Policy-08-04}"
: "${TERMS_URL:=https://telegra.ph/Saboora-Terms-of-Service-08-04}"

# Optional: load SENTRY_DSN from .env.local / .env.server / environment
_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -z "${SENTRY_DSN:-}" ]]; then
  for f in "$_ROOT/.env.local" "$_ROOT/.env" "$_ROOT/.env.server"; do
    if [[ -f "$f" ]]; then
      # shellcheck disable=SC1090
      _line="$(grep -E '^[[:space:]]*SENTRY_DSN=' "$f" | tail -n1 || true)"
      if [[ -n "$_line" ]]; then
        SENTRY_DSN="${_line#*=}"
        SENTRY_DSN="${SENTRY_DSN%\"}"
        SENTRY_DSN="${SENTRY_DSN#\"}"
        SENTRY_DSN="${SENTRY_DSN%\'}"
        SENTRY_DSN="${SENTRY_DSN#\'}"
        export SENTRY_DSN
        break
      fi
    fi
  done
fi
unset _line f

SABORA_DART_DEFINES=(
  "--dart-define=SUPABASE_URL=$SUPABASE_URL"
  "--dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY"
  "--dart-define=PRIVACY_POLICY_URL=$PRIVACY_POLICY_URL"
  "--dart-define=TERMS_URL=$TERMS_URL"
)

if [[ -n "${SENTRY_DSN:-}" ]]; then
  SABORA_DART_DEFINES+=("--dart-define=SENTRY_DSN=$SENTRY_DSN")
  echo "==> Sentry: enabled (DSN length ${#SENTRY_DSN})" >&2
else
  echo "==> Sentry: disabled (set SENTRY_DSN in .env.local or environment)" >&2
fi
