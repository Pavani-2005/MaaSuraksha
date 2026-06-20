#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────
# MaaSakhi demo seeder.
# Populates a coherent 5-tier dataset using the app's OWN endpoints:
#   • hierarchy (BMO → Supervisor → ASHA) via the admin panel
#   • patients via simulated WhatsApp messages to /whatsapp
# Idempotent: clears patient-facing tables first so re-runs are clean.
# Requires: app running on $PORT (default 5000), Docker Postgres up.
# ─────────────────────────────────────────────────────────────────
set -euo pipefail
cd "$(dirname "$0")"
B="http://localhost:${PORT:-5000}"
CJ="$(mktemp)"

echo "→ Resetting patient-facing tables…"
docker exec -e PGPASSWORD=demo maasakhi_pg psql -U postgres -d maasakhi -q -c \
  "TRUNCATE patients, symptom_logs, asha_alerts, asha_visits, anc_records, escalation_log RESTART IDENTITY;" >/dev/null

echo "→ Admin login…"
curl -s -c "$CJ" -b "$CJ" -X POST "$B/admin/login" \
  -d "username=admin&password=maasakhi2026" -o /dev/null

echo "→ Seeding hierarchy (BMO → Supervisor → ASHA)…"
curl -s -b "$CJ" -X POST "$B/admin/add-bmo" \
  --data-urlencode "bmo_id=BMO_001" --data-urlencode "name=Dr. Anil Kumar" \
  --data-urlencode "phone=whatsapp:+919800000001" \
  --data-urlencode "block_name=Rampur" --data-urlencode "district=Sitapur" -o /dev/null
curl -s -b "$CJ" -X POST "$B/admin/add-supervisor" \
  --data-urlencode "supervisor_id=SUP_001" --data-urlencode "name=Meena Sharma (ANM)" \
  --data-urlencode "phone=whatsapp:+919800000002" \
  --data-urlencode "block_name=Rampur" --data-urlencode "district=Sitapur" \
  --data-urlencode "bmo_id=BMO_001" -o /dev/null
curl -s -b "$CJ" -X POST "$B/admin/add-asha" \
  --data-urlencode "asha_id=ASHA_001" --data-urlencode "name=Kavita Yadav" \
  --data-urlencode "phone=whatsapp:+919800000003" --data-urlencode "village=Rampur" \
  --data-urlencode "block_name=Rampur" --data-urlencode "district=Sitapur" \
  --data-urlencode "supervisor_id=SUP_001" -o /dev/null

# Register a patient through the real WhatsApp state machine, then a symptom.
reg() { # phone name week address
  local ph="$1" nm="$2" wk="$3" addr="$4"
  for body in "hi" "$nm" "Telugu" "$wk" "Rampur" "$addr"; do
    curl -s -X POST "$B/whatsapp" --data-urlencode "From=$ph" \
         --data-urlencode "Body=$body" -o /dev/null
  done
}
sym() { curl -s -X POST "$B/whatsapp" --data-urlencode "From=$1" \
             --data-urlencode "Body=$2" -o /dev/null; }

echo "→ Registering patients via simulated WhatsApp…"
reg "whatsapp:+919900112233" "Sunita Devi"  20 "House 12, Rampur"
sym "whatsapp:+919900112233" "I have heavy bleeding and severe headache with blurred vision"

reg "whatsapp:+919900223344" "Pooja Kumari" 28 "Near Govt School, Rampur"
sym "whatsapp:+919900223344" "I feel a little tired today, mild back pain"

reg "whatsapp:+919900334455" "Reena Bano"   33 "Ward 4, Rampur"
sym "whatsapp:+919900334455" "I have severe abdominal pain and my baby is not moving"

reg "whatsapp:+919900445566" "Anjali Singh"  14 "Ward 2, Rampur"
sym "whatsapp:+919900445566" "mild nausea in the morning"

echo "✅ Seed complete."
echo
echo "Demo URLs (open in browser):"
echo "  Homepage     : $B/"
echo "  Admin panel  : $B/admin/login        (admin / maasakhi2026)"
echo "  ASHA dash    : $B/dashboard/ASHA_001"
echo "  Supervisor   : $B/supervisor/SUP_001"
echo "  BMO dash     : $B/bmo/BMO_001"
