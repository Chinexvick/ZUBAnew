# Nuru Admin ↔ engine: what controls what

Rule: the dashboard can **steer** the engine, never **weaken** it. Every value has a safe range in the
engine's own code; the engine clamps or rejects anything outside it.

| Engine feature (code) | Dashboard control | Safe limits in the engine |
|---|---|---|
| Data policy + switches (`nuru/policy.py`, `platform/switches.py`) | Data sources, Voices, API keys (provider switch) | `NURU_POLICY_CEILING` caps the policy; local admin API read-only while managed |
| Dataset quality rules (`configs/qc.yaml`, `nuru/config.qc`) | Engine settings → Recording quality | `QC_BOUNDS` |
| Voice training defaults (`configs/voices.yaml`, `control.training_defaults`) | Engine settings → Voice training | base model allow-list, numeric ranges |
| Training jobs (`control.run_worker`, `HANDLERS`) | Training jobs | `validate_job`: kinds, names, ranges; no shell; provider keys never passed to child processes |
| Uploads (`platform/quarantine.py`) | Engine settings → Uploads | can only lower `MAX_BYTES` / 4 h, formats ⊆ `ALLOWED_MEDIA`; magic-byte sniffing + sandboxed probe always on |
| Language detection reliability (`engine.detect`) | Engine settings → Text engine | 1–10 words, 1–60 letters |
| Model choice (`engine.langid`, `_restore_candidates`) | Models & releases (release / reject / roll back) | rejected & retired models never load; live models load first |
| Number readers (`nuru/lang/numbers`) | Languages → Reading numbers aloud; Native review (number checks) | only languages with a reader |
| Routing (`platform/router.py`) | Routing (voice, tone restoration, detection) | modes, 0.1–60 s, engines must have an adapter |
| Provider adapters (`platform/providers.py`) | API keys | keys only for known names, memory only |
| API access (`serve/guard.py`, `serve/app.py`, `serve/text_api.py`) | API clients; App & API switches | SHA-256 key fingerprints; hard text limits 600 / 5000; fails closed if settings cannot load |
| Release gates 1–5 (`platform/gates.py`) | Models & releases; Native review; Engine settings → Release rules | engine reports gates 1, 3, 5; people decide 2, 4; two admins approve |
| Engine security (`platform/crypto.py`) | Engine connection → Engine security | read-only report |

Link security: HTTPS only, redirects refused (the token cannot be forwarded), tokens expire,
last good config cached (without keys) so a dashboard outage loosens nothing.
