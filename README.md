# Nuru Admin

Control room for the Nuru engine.

Pages: Overview (alerts, pipeline, engine status) · Languages (live switch, voice, default voice, pass mark,
training per language) · Data sources (policy + switches) · Voices (library, samples, train, default) ·
Native review (reviewer workspace: tone/spelling, recordings, voice naturalness, translation; results &
corrections) · Reviewers & team (invite links, roles, native languages, coverage) · Models & releases
(5 gates, safety check, two-admin approval, release, rollback) · Training jobs (queue for the GPU engine) ·
Routing (mode, time limit, engine order per task) · API keys (encrypted vault + provider switches) ·
Engine connection (tokens, heartbeat) · App & API switches (public API, maintenance, privacy, limits,
quality bars) · Activity log (hash-chained) · Account & security (password, 2-step sign-in, devices).

Roles: admin (everything), reviewer (only Native review for their languages), viewer (read-only).

- UI: Vite + React (`src/`). API: Vercel functions (`api/`). Database: Neon (`nuru_admin`).
- No secrets in this repository. Server-side Vercel environment variables:
  `DATABASE_URL` (least-privilege role), `VAULT_KEY` (AES-256-GCM for API keys), `TOKEN_PEPPER`.
- Admin password is stored only as an scrypt hash in the database.

## Security
- `__Host-` session cookie: HttpOnly, Secure, SameSite=Strict; 12 h lifetime, 60 min idle timeout.
- Every change: same-origin check + custom header; reason required; written to an append-only,
  SHA-256 hash-chained audit table (UPDATE/DELETE blocked by trigger and revoked from the app role).
- Login: scrypt (N=2^15), constant-time compare, 5 failures per email / 20 per IP per 15 min lockout.
- Provider keys encrypted with AES-256-GCM (provider-bound AAD); never returned to the browser.
- Engine tokens: 256-bit random, stored as HMAC-SHA256 with a server pepper, revocable.
- Strict CSP, HSTS, frame-ancestors none, noindex.

## Engine
The Nuru engine sets `NURU_ADMIN_URL` and `NURU_ENGINE_TOKEN`, then reads
`GET /api/engine/config` for live switches (and API keys when the token allows).
