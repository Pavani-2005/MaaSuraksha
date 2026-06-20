#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────
# MaaSakhi launcher — loads .env then starts the Flask app.
# The app reads os.environ directly (no dotenv), so we export here.
# Usage:  ./run_demo.sh
# ─────────────────────────────────────────────────────────────────
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "❌ .env not found. Copy .env.example → .env and fill it in."
  exit 1
fi

# Export every non-comment line from .env into the environment
set -a
# shellcheck disable=SC1091
source .env
set +a

PYBIN=".venv/bin/python"
[ -x "$PYBIN" ] || PYBIN="python3"

echo "🌿 Starting MaaSakhi on http://localhost:${PORT:-5000}"
echo "   DB:    ${DATABASE_URL%%@*}@…"
echo "   Groq:  $([ -n "${GROQ_API_KEY:-}" ] && echo 'configured (AI triage ON)' || echo 'EMPTY (rule-based fallback)')"
echo "   Twilio:$([ -n "${TWILIO_ACCOUNT_SID:-}" ] && echo ' configured (real WhatsApp ON)' || echo ' EMPTY (simulate via POST /whatsapp)')"
exec "$PYBIN" app.py
