# Where the four Nuru briefs stand

Tracks the Master Architecture, Strategy & Build, Autonomous Learning, and Post-Quantum Security
briefs (December 2026). A control counts as done only with evidence: a test, a measured report, or
a file you can open.

**Status key:**
- ✅ done, with evidence
- 🟡 built, not yet proven end to end
- 📐 designed
- ⬜ not started

## Data and language
| Requirement | Status | Evidence |
|---|---|---|
| Source inventory with links, licence, coverage | ✅ | `configs/speech/sources.yaml`, `reports/speech_coverage.md` (223 African languages with open native speech; exact Omnilingual hours/speakers) |
| Language profiles: codes, script, tone, orthography | ✅ | `configs/lang/registry.yaml` (48 languages), `nuru/lang` |
| Licence/provenance on every record; configurable policy | ✅ | `nuru/policy.py`, `TextRecord`, clip schema; `test_data_policy_levels` |
| Speaker- and document-disjoint splits; leakage checks | ✅ | `corpus.schema.split_of`; gate 1 (`test_gate1_catches_leakage…`) |
| Connectors: WaxalNLP, FLEURS, Omnilingual, BibleTTS, Kallaama, OpenSLR 32/86, NaijaVoices, VoiceAfrica, ANV-ZA, Common Voice | 🟡 | `nuru/sources/*`; OpenSLR 86 verified end to end (3,236 clips, 36 speakers) |
| Sunbird, Lelapa, Google/Azure provider adapters | 📐 | `router.Engine` interface ready; needs API keys |
| Research agents (web/RSS/YouTube metadata discovery) | 📐 | Quarantine and permissions built first (`quarantine.py`, DB roles) |

## Models and learning
| Requirement | Status | Evidence |
|---|---|---|
| Language ID with per-language scores and short-input reliability | ✅ | `reports/text_engine_v1.md`: 98.9 % sentences, 92.5 % on 3 words, macro-F1 0.987 |
| Orthography/tone restoration | ✅ | Same report; 8 languages, beats or matches the dictionary baseline |
| TTS: language adaptation + per-speaker voices | 🟡 | `train_voice.py --multi-speaker`, Colab notebook; first GPU run pending |
| ASR baseline and fine-tune | 🟡 | `recipes/asr/`; Omnilingual baseline script ready, not yet run |
| Translation | 🟡 | `recipes/mt/finetune_madlad.py` (smoke-tested loop) |
| Conversational brain | 🟡 | `recipes/llm/` (114k SFT examples built) |
| Champion/challenger, registry, rollback | ✅ | `nuru/platform/modelreg.py` + DB trigger; `test_release_requires_five_gates…` |
| Five quality gates | ✅ | `nuru/platform/gates.py` (each gate tested) |
| Active learning / disagreement queue | 📐 | `data.transcript_hypothesis` stores every engine's output |

## Platform, API, trainer programme
| Requirement | Status | Evidence |
|---|---|---|
| Database schema for every brief entity | ✅ | `infra/db/001_schema.sql` (sources, assets, hypotheses, lexicon, reviews, snapshots, runs, models, gates, releases, trainers, tasks, submissions, ledger, security events, incidents, audit, crypto inventory) |
| Least-privilege permission matrix in the DB | ✅ | `infra/db/002_roles.sql`; `test_research_role_can_only_write_quarantine` |
| Router: cascade, deadlines, breakers, fallback, calibrated selection | ✅ | `nuru/platform/router.py`; 4 router tests; wired to Nuru text engines |
| API keys (hashed, scoped, shown once) | ✅ | `nuru/platform/keys.py` |
| Public `/v1` endpoints per the brief | 🟡 | `/v1/nuru/detect`, `/restore`, `/normalize`, `/languages`, `/speak` exist; `/v1/audio/transcriptions`, `/translations` await models |
| Trainer programme: apply, screen, tasks, review, rewards | 🟡 | Schema + immutable ledger tested; services and app UI after the designer's screens |
| Control Room / SOC dashboard | ⬜ | Waiting for the dashboard reference design; data model is ready (`sec.*`) |

## Security and post-quantum
| Requirement | Status | Evidence |
|---|---|---|
| NIST PQ algorithms via maintained library | ✅ | ML-DSA-65 + Ed25519 signing, ML-KEM-768 + X25519 HPKE (`test_hybrid_signature…`, `test_pq_hybrid_sealing…`) |
| Argon2id passwords | ✅ | `test_argon2id_passwords` |
| Tamper-evident audit log | ✅ | `test_audit_log_is_append_only_and_chained` |
| Signed model releases; tamper detection | ✅ | `test_gate5_detects_tampered_artifact`, signed release record verified in DB test |
| Ingestion sandbox and prompt-injection flagging | ✅ | `test_quarantine_admits_audio_and_rejects_disguised_files` |
| Immutable reward ledger | ✅ | `test_reward_ledger_is_immutable` |
| Hybrid TLS verified at every hop | ⬜ | Checklist in `SECURITY_PQ.md`; needs the production edge |
| KMS/HSM custody, independent log account, restore drill, pen test, crypto review, red team | ⬜ | Required before production; not claimed |
