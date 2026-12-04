# Architecture decision records

Short records of the decisions behind the Nuru platform. Each one states what we chose, why, and
what would make us change it.

## ADR-001 · Hybrid platform, not a model trained from scratch
**Decision.** Start every engine from the strongest open model with a commercial licence
(Qwen3-TTS, Omnilingual ASR, MADLAD-400, a Qwen-family LLM). Adapt it with native African data,
and put Nuru's own evaluation, routing and data in front of it. Nuru trains its own models where no
open model is good enough, such as the language identifier and the tone/orthography restorer.
**Why.** The quality ceiling is set by native data and evaluation discipline, not by pre-training
from zero. This gets us to measurable quality in weeks.
**Revisit when** a language's benchmark plateaus below its gate despite more data.

## ADR-002 · Five trust zones, enforced in PostgreSQL
**Decision.** Use the schemas `control`, `data`, `ml`, `trainer` and `sec`, with nine NOLOGIN service
roles and row-level security (`infra/db/`). The rules that must never be bypassed live in the
database, not only in application code:
- the hash-chained audit log can only be appended to;
- reward ledger rows can never be changed;
- research and trainer roles can only write to quarantine;
- production inference can only see canary or production models;
- canary or production requires all five gates, two distinct human approvers who are not the
  proposer, an artifact signature, and a signed release record.

**Why.** An application bug or a compromised agent token cannot promote a model or rewrite history.
**Status.** Implemented and tested against PostgreSQL 16 (`tests/test_platform.py`).

## ADR-003 · Post-quantum cryptography from maintained libraries only
**Decision.** Use pyca/cryptography on OpenSSL 3.5+ (`nuru/platform/crypto.py`):

| Use | Algorithms |
|---|---|
| Artifact and release signing | Hybrid Ed25519 + ML-DSA-65 (FIPS 204); both signatures must verify |
| Sealing backups and secrets | HPKE with ML-KEM-768 + X25519, HKDF-SHA-256, AES-256-GCM |
| Data at rest | AES-256-GCM envelope encryption |
| Integrity | SHA-384 |
| Passwords | Argon2id |
| API keys | HMAC-SHA-256 with a pepper |

Every envelope names its algorithms (crypto agility). Nothing custom is used: no new primitives,
parameters or protocols.
**Transport.** Hybrid TLS 1.3 (X25519MLKEM768) is terminated by the edge provider; support must be
verified at every termination point (see SECURITY_PQ.md).
**Revisit when** SLH-DSA is needed for very long-lived roots of trust, or when KMS/HSM vendors
expose ML-DSA natively. In that case, move signing keys into the HSM.

## ADR-004 · Five gates before any release
**Decision.** Datasets, lexicon batches, adapters and models all pass the same five gates
(`nuru/platform/gates.py`):
1. data integrity;
2. native-speaker validation;
3. independent comparison;
4. benchmark and safety;
5. release and security.

Gate results are stored per model. Approvals are human-only actions.
**Why.** This lets Nuru learn continuously while every change earns its place through evidence.
Research agents can propose but never approve.

## ADR-005 · Router: cascade first, second opinion only when worth it
**Decision.** `nuru/platform/router.py` works as follows:
- **fast** mode calls Nuru's best engine only.
- **balanced** mode asks a second engine only below a confidence threshold, inside the deadline.
- **high_accuracy** mode calls up to three engines in parallel.

Results are selected by confidence × measured per-language quality, never by majority vote.
Disagreement lowers the reported confidence. Every engine sits behind a circuit breaker, and the
primary gets 60 % of the budget so a hung engine cannot sink the request.
**Why.** This keeps the API fast and cheap while using external providers as evidence, not
authority.

## ADR-006 · Data policy as a switch, licence on every record
**Decision.** `NURU_DATA_POLICY` = `commercial` | `open` (default) | `all`. Every clip and
sentence carries `licence` and `commercial`; snapshots record their licence mix; model cards
compute a verdict from lineage. Non-commercial sets (NaijaVoices, VoiceAfrica) are only used under
`all`, in separate builds.
**Why.** The founder's counsel decides licence questions. Engineering's job is to keep exact
provenance, so any decision can be applied without retraining everything.

## ADR-007 · Native speakers first for voices
**Decision.** Build each language's TTS in three steps:
1. Language adaptation on all its native speakers.
2. One voice per consenting speaker.
3. Native listening and tone minimal-pair gates.

Never clone a person without their written permission.
**Why.** Native data is what makes the voice sound native.

## ADR-008 · Compute
**Decision now.** Use Colab Pro (A100/L4) for training rounds, with checkpoints on Drive.
**Next.** Move to a managed GPU provider with API scheduling once a model passes its gates and
needs serving. Use separate pools for inference, training, evaluation and ingestion. Training is
pre-emptible and checkpointed; inference keeps warm replicas.
**Revisit when** monthly GPU spend or latency service-level objectives justify reserved capacity.
