# Threat model

Assume breach. The goal is not "unhackable". Compromise should be hard, the blast radius small,
detection fast and recovery tested.

**Status key:**
- ✅ implemented and tested (test named)
- 🟡 implemented, not yet tested end to end
- 📐 designed, not built
- ⏳ needs infrastructure that doesn't exist yet

## Trust boundaries

```
 Internet ──► Edge (WAF, DDoS, TLS) ──► API gateway ──► Router ──► Model workers (read-only approved models)
                                              │
 Research agents ──► Quarantine ──► Ingest/QC ──► Review ──► Snapshots ──► Training ──► Gates ──► Release
   (no secrets,       (sandboxed       (pseudonymous      (native        (pinned,      (humans
    no prod DB)        decode)          speakers)          reviewers)     signed cfg)   approve)
                                              │
                                  sec: audit chain · security events · incidents
```

## Threats and controls

| # | Threat | Where | Control | Status |
|---|---|---|---|---|
| T1 | Stolen API key used for abuse or model extraction | gateway | Keys hashed with HMAC and a pepper, shown once, scoped, expiry/revocation, per-key credit limit, usage metering with request-id idempotency | ✅ keys (`test_api_keys_are_random_hashed_and_masked`) · 🟡 schema · 📐 anomaly detection |
| T2 | Credential stuffing on dashboards | control plane | Argon2id, passkeys/MFA for admins, rate limits, breached-password check | ✅ Argon2id · 📐 passkeys/MFA |
| T3 | Compromised research agent writes poisoned data straight into training | data | DB role `nuru_research` can only insert `zone='quarantine'` (row-level security); reviews and gate 1 required to move on | ✅ `test_research_role_can_only_write_quarantine` |
| T4 | Prompt injection hidden in captions, transcripts or web pages | ingestion, LLM tools | Text stored as inert data; instruction-like content flagged; agents have no tool that executes collected text | ✅ flagging (`test_quarantine_admits_audio…`) · 📐 LLM tool sandbox |
| T5 | Malicious media file (parser exploit, decompression bomb) | ingestion | Magic-byte sniffing, size limits, decoding in an isolated child process with CPU/memory/file limits | ✅ `test_quarantine_…` |
| T6 | Model promoted without evaluation, or by the agent that built it | ml | DB trigger: 5 gates + 2 distinct human approvers, not the proposer + signature + signed release record | ✅ `test_release_requires_five_gates…` |
| T7 | Tampered model weights (backdoor) | registry, serving | SHA-384 manifest signed with hybrid Ed25519 + ML-DSA-65; gate 5 re-hashes every file | ✅ `test_gate5_detects_tampered_artifact` · 📐 verify at load time in workers |
| T8 | Insider or attacker rewrites history | sec | Audit log append-only (trigger) and SHA-384 hash chain; `sec.verify_audit_chain()` finds the first altered row even if triggers were disabled | ✅ `test_audit_log_is_append_only_and_chained` · ⏳ ship to an independent logging account |
| T9 | Trainer fraud (replays, synthetic voices, farming rewards) | trainer | Unique audio fingerprint, random challenge phrases, hidden gold tasks, rewards only after acceptance, immutable ledger | ✅ ledger immutability · 🟡 schema for fingerprints/gold · 📐 scoring service |
| T10 | Harvest-now-decrypt-later on backups and exported secrets | storage | HPKE with hybrid ML-KEM-768 + X25519 sealing; AES-256 at rest | ✅ `test_pq_hybrid_sealing…` · ⏳ KMS/HSM custody |
| T11 | Harvest-now-decrypt-later on API traffic | edge | Hybrid TLS 1.3 at the edge | ⏳ verify per termination point (SECURITY_PQ.md) |
| T12 | Data leakage across train/test (inflated scores) | evaluation | Gate 1 checks ids, content hashes and speakers across splits; document-level text splits | ✅ `test_gate1_catches_leakage…` |
| T13 | Provider outage or slow provider | router | Deadlines, primary budget share, circuit breakers, fallback | ✅ router tests |
| T14 | Provider answers treated as truth | learning loop | Stored as hypotheses with engine name; never labels without human review; disagreement lowers confidence | ✅ router · 🟡 `data.transcript_hypothesis` |
| T15 | Wallet or treasury compromise via Nuru | ZUBA | Nuru holds no seed phrases or signing keys; rewards are a ledger; payouts by a separate multisig process | 📐 by design: no table or role holds wallet keys |
| T16 | Supply-chain compromise (dependencies, images) | CI | Pinned requirements, SBOM, image scanning, signed builds | 📐 |
| T17 | Personal data in logs | all | `keys.mask`, no tokens/passwords in events, pseudonymous speaker ids | 🟡 |

## Not claimed

- No penetration test, red-team exercise or cryptographic implementation review has been done yet.
- No restore drill or independent log shipping exists yet. All are required before production
  (SECURITY_PQ.md, acceptance list).
