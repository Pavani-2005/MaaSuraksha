# MaaSakhi — Setup & Credentials Guide

This guide lists **every secret the app needs, where to get it, and what
breaks without it**. Three of the values are required for a meaningful run;
the rest are optional and only unlock the "live" integrations.

---

## TL;DR — fastest path to a running demo

```bash
# 1. Postgres (throwaway, via Docker)
docker run -d --name maasakhi_pg \
  -e POSTGRES_PASSWORD=demo -e POSTGRES_DB=maasakhi \
  -p 5544:5432 postgres:16-alpine

# 2. Python deps
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt python-dotenv

# 3. .env is already filled with the demo DATABASE_URL + SECRET_KEY.
#    (Leave GROQ/TWILIO empty for the offline demo.)

# 4. Run + seed
./run_demo.sh          # terminal 1  → http://localhost:5000
./seed_demo.sh         # terminal 2  → loads demo patients & hierarchy
```

Login to the admin panel at `/admin/login` with **`admin` / `maasakhi2026`**.

---

## What each credential is, and where to get it

| Variable | Required? | What it powers | Without it |
|---|---|---|---|
| `DATABASE_URL` | **Yes** | All data: patients, alerts, the 5-tier hierarchy, every dashboard | App boots in "memory mode" — every screen empty, no login works |
| `SECRET_KEY` | **Yes** | Flask session signing (admin login) | Sessions insecure / unstable; pre-filled for you |
| `PORT` / `DEBUG` | optional | Web server port (default 5000) and Flask debug | Defaults are fine |
| `GROQ_API_KEY` | recommended | LLM symptom triage (`llama-3.3-70b`) + Hindi voice notes (`whisper-large-v3`) | Falls back to **rule-based** triage. English danger words work; **Romanized-Hindi danger signs are missed** |
| `TWILIO_ACCOUNT_SID` | optional | Receiving + sending real WhatsApp messages | Bot still fully demoable via simulated POSTs to `/whatsapp`; only outbound sends are skipped |
| `TWILIO_AUTH_TOKEN` | optional | Same as above | Same as above |
| `ASHA_NUMBER` | optional | WhatsApp number that receives escalation pings | Escalation logic still runs in DB; no real ping sent |

---

### 1. `DATABASE_URL`  (PostgreSQL — REQUIRED)

The app uses PostgreSQL-specific SQL (`SERIAL`, `NOW()`, `ALTER TABLE … IF
NOT EXISTS`), so SQLite is **not** a drop-in. Pick one:

- **Local Docker (fastest, used by this demo):**
  `postgresql://postgres:demo@localhost:5544/maasakhi`
- **Neon** (free, serverless): https://neon.tech → create project → copy the
  connection string. (Code auto-rewrites `postgres://` → `postgresql://`.)
- **Supabase**: https://supabase.com → Project Settings → Database → URI.
- **Railway**: https://railway.app → add PostgreSQL plugin → copy `DATABASE_URL`.

Tables are created automatically on first boot (`init_db()`), and a default
admin (`admin` / `maasakhi2026`) is seeded.

### 2. `SECRET_KEY`  (REQUIRED — already generated)

Any long random string. Regenerate with:
```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
```

### 3. `GROQ_API_KEY`  (free, recommended)

1. Go to **https://console.groq.com** and sign in (Google/GitHub).
2. Left sidebar → **API Keys** → **Create API Key**.
3. Copy the `gsk_...` value into `.env`.

Free tier, no credit card. Powers both the symptom analyzer and Hindi voice
transcription. **Strongly recommended for the demo** — without it, a patient
typing "mujhe bleeding ho rahi hai" (Romanized Hindi) is told she's normal.

### 4. Twilio WhatsApp  (`TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `ASHA_NUMBER`)

Only needed for **real** WhatsApp. For a hackathon demo you usually don't need
this — you can drive the bot with simulated POSTs (see `seed_demo.sh`). To go
live:

1. **https://console.twilio.com** → sign up (free trial).
2. Dashboard shows **Account SID** and **Auth Token** → copy both into `.env`.
3. **Messaging → Try it out → Send a WhatsApp message** to open the WhatsApp
   **Sandbox**. Follow the "join <code>" instruction from your phone.
4. In the sandbox settings, set **"When a message comes in"** to your public
   webhook URL: `https://<your-ngrok-domain>/whatsapp` (POST).
5. Expose your local app publicly with ngrok (the repo ships `ngrok.exe` for
   Windows; on Linux use the `ngrok` package):
   ```bash
   ngrok http 5000
   ```
   Copy the `https://…ngrok…` URL into the Twilio sandbox webhook field.
6. `ASHA_NUMBER` = the WhatsApp number (format `whatsapp:+91XXXXXXXXXX`) that
   should receive escalation alerts during the demo.

The sandbox `from` number is already hard-coded in the app as
`whatsapp:+14155238886` (Twilio's shared sandbox sender).

---

## What works at each credential level

| You have… | What you can demo |
|---|---|
| `DATABASE_URL` only | Full web app: admin panel, all 4 dashboards, hierarchy management, the WhatsApp bot **driven by simulated POSTs**, rule-based triage (English) |
| `+ GROQ_API_KEY` | Real AI multilingual symptom triage + Hindi voice-note transcription |
| `+ Twilio + ngrok` | End-to-end **live WhatsApp**: a real phone chats with the bot and ASHA workers get real escalation pings |

---

## Troubleshooting

- **Every screen empty / can't log in** → `DATABASE_URL` not set or Postgres
  not reachable. Check `docker ps` and the host/port in `.env`.
- **`.env` ignored** → the app reads `os.environ` directly; always launch via
  `./run_demo.sh` (it does `set -a; source .env`) rather than `python app.py`.
- **`psycopg2` install fails** → use the `psycopg2-binary` wheel (already in
  `requirements.txt`).
- **Port 5000 busy** → set `PORT=5001` in `.env`.
