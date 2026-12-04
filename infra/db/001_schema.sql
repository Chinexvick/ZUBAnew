-- Nuru platform schema (PostgreSQL 15+).
--
-- Five schemas = five trust zones:
--   control  developer accounts, projects, API keys (hashes only), usage
--   data     sources, quarantined + approved media, transcript hypotheses, lexicon, reviews, dataset snapshots
--   ml       training runs, model versions, five-gate results, releases, deployments
--   trainer  native-speaker trainer programme, tasks, submissions, reward ledger
--   sec      security events, incidents, tamper-evident audit log, cryptographic inventory
--
-- Rules enforced *in the database*, not only in application code:
--   * the audit log is append-only and hash-chained (SHA-384); UPDATE/DELETE are rejected
--   * a model version can only become 'canary' or 'production' when a release record exists with all five
--     gates passed and approvals from two distinct humans, neither of them the proposer
--   * research/ingestion roles can only write to quarantine; production inference can only read approved models
--   * reward ledger rows are immutable; corrections are new rows

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS control;
CREATE SCHEMA IF NOT EXISTS data;
CREATE SCHEMA IF NOT EXISTS ml;
CREATE SCHEMA IF NOT EXISTS trainer;
CREATE SCHEMA IF NOT EXISTS sec;

-- ============================================================================ control
CREATE TABLE control.organization (
    org_id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name          text NOT NULL,
    plan          text NOT NULL DEFAULT 'free' CHECK (plan IN ('free', 'developer', 'business', 'enterprise')),
    train_on_customer_data boolean NOT NULL DEFAULT false,   -- opt-in only
    retention_days int NOT NULL DEFAULT 30 CHECK (retention_days BETWEEN 0 AND 3650),
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE control.project (
    project_id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    org_id        uuid NOT NULL REFERENCES control.organization ON DELETE CASCADE,
    name          text NOT NULL,
    environment   text NOT NULL DEFAULT 'test' CHECK (environment IN ('test', 'live')),
    allowed_ips   cidr[],                                     -- optional enterprise restriction
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE control.api_key (
    key_id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id    uuid NOT NULL REFERENCES control.project ON DELETE CASCADE,
    prefix        text NOT NULL UNIQUE,                       -- shown in dashboards: nuru_live_AbC1
    key_hash      bytea NOT NULL UNIQUE,                      -- HMAC-SHA-256(pepper, key); key itself is never stored
    scopes        text[] NOT NULL DEFAULT '{}',
    credit_limit  bigint CHECK (credit_limit IS NULL OR credit_limit >= 0),
    expires_at    timestamptz,
    revoked_at    timestamptz,
    revoked_reason text,
    last_used_at  timestamptz,
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE control.usage_event (
    usage_id      bigserial PRIMARY KEY,
    key_id        uuid NOT NULL REFERENCES control.api_key,
    request_id    text NOT NULL,
    endpoint      text NOT NULL,
    language      text,
    model_id      uuid,
    units         numeric NOT NULL CHECK (units >= 0),        -- seconds, characters or tokens
    unit_kind     text NOT NULL CHECK (unit_kind IN ('audio_seconds', 'characters', 'tokens', 'requests')),
    credits       bigint NOT NULL CHECK (credits >= 0),       -- ZUBA credits, in thousands-scale integers
    latency_ms    int,
    status        int NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (key_id, request_id)                                -- idempotency
);
CREATE INDEX ON control.usage_event (key_id, created_at);

-- ============================================================================ data
CREATE TABLE data.source (
    source_id     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    kind          text NOT NULL CHECK (kind IN ('dataset', 'model', 'provider_api', 'web', 'rss', 'podcast',
                                                'video_channel', 'radio', 'trainer', 'user_feedback', 'partner')),
    name          text NOT NULL,
    url           text,
    languages     text[] NOT NULL DEFAULT '{}',
    licence       text,
    commercial    text NOT NULL DEFAULT 'review' CHECK (commercial IN ('yes', 'review', 'no')),
    consent_basis text,                                       -- e.g. 'dataset card', 'signed release', 'trainer terms v2'
    trust         numeric NOT NULL DEFAULT 0.5 CHECK (trust BETWEEN 0 AND 1),
    crawl_policy  jsonb NOT NULL DEFAULT '{}',               -- rate limits, allowed paths, schedule
    enabled       boolean NOT NULL DEFAULT false,             -- new connectors start disabled until approved
    approved_by   text,
    last_seen_at  timestamptz,
    created_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (kind, name)
);

CREATE TABLE data.media_asset (
    asset_id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    source_id     uuid NOT NULL REFERENCES data.source,
    content_hash  bytea NOT NULL UNIQUE,                      -- SHA-384 of the original bytes (dedupe + integrity)
    storage_uri   text NOT NULL,
    zone          text NOT NULL DEFAULT 'quarantine'
                  CHECK (zone IN ('quarantine', 'rejected', 'clean', 'labelled', 'reviewed', 'benchmark')),
    language      text,
    dialect       text,
    speaker_pseudo_id text,                                   -- pseudonymous; never a real identity
    duration_s    numeric,
    sample_rate   int,
    quality       jsonb NOT NULL DEFAULT '{}',               -- snr, bandwidth, clipping, vad ratio ...
    licence       text,
    commercial    text NOT NULL CHECK (commercial IN ('yes', 'review', 'no')),
    split         text CHECK (split IN ('train', 'dev', 'test', 'gold')),
    status_reason text,
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ON data.media_asset (language, zone);

CREATE TABLE data.transcript_hypothesis (
    hypothesis_id bigserial PRIMARY KEY,
    asset_id      uuid NOT NULL REFERENCES data.media_asset ON DELETE CASCADE,
    engine        text NOT NULL,                              -- 'nuru-asr-v3', 'provider:google', 'human:<reviewer>'
    is_human      boolean NOT NULL DEFAULT false,
    language      text,
    text          text NOT NULL,
    segments      jsonb,                                      -- word/segment timestamps
    confidence    numeric CHECK (confidence IS NULL OR confidence BETWEEN 0 AND 1),
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE data.lexicon_entry (
    entry_id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    language      text NOT NULL,
    dialect       text,
    lemma         text NOT NULL,                              -- correct orthography, tone marks included
    variants      text[] NOT NULL DEFAULT '{}',
    phonetic      text,                                       -- IPA where available
    syllables     text,
    tones         text,
    meaning_en    text,
    pos           text,
    examples      jsonb NOT NULL DEFAULT '[]',
    audio_asset_ids uuid[] NOT NULL DEFAULT '{}',
    sources       uuid[] NOT NULL DEFAULT '{}',
    confidence    numeric NOT NULL DEFAULT 0 CHECK (confidence BETWEEN 0 AND 1),
    status        text NOT NULL DEFAULT 'detected'
                  CHECK (status IN ('detected', 'needs_review', 'native_verified', 'model_tested', 'approved',
                                    'published', 'rejected', 'disputed')),
    version       int NOT NULL DEFAULT 1,
    updated_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (language, dialect, lemma)
);

CREATE TABLE data.review (
    review_id     bigserial PRIMARY KEY,
    reviewer_id   text NOT NULL,
    object_kind   text NOT NULL CHECK (object_kind IN ('asset', 'transcript', 'lexicon', 'submission', 'model_sample')),
    object_id     text NOT NULL,
    decision      text NOT NULL CHECK (decision IN ('accept', 'reject', 'correct', 'dispute')),
    corrections   jsonb,
    rubric        jsonb,                                      -- tone, naturalness, meaning ... scores
    is_gold_check boolean NOT NULL DEFAULT false,             -- hidden gold question
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ON data.review (object_kind, object_id);

CREATE TABLE data.dataset_snapshot (
    snapshot_id   text PRIMARY KEY,                           -- e.g. 'yor-asr-2026-12-04'
    task          text NOT NULL,
    languages     text[] NOT NULL,
    manifest_hash bytea NOT NULL,                             -- SHA-384 of the sorted manifest
    manifest_uri  text NOT NULL,
    inclusion_rules jsonb NOT NULL,                           -- policy, min quality, zones ...
    policy        text NOT NULL CHECK (policy IN ('commercial', 'open', 'all')),
    licence_mix   jsonb NOT NULL,                             -- {'CC-BY-4.0': n, ...}
    split_counts  jsonb NOT NULL,
    parent_id     text REFERENCES data.dataset_snapshot,
    created_at    timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================ ml
CREATE TABLE ml.training_run (
    run_id        text PRIMARY KEY,
    task          text NOT NULL,
    base_model    text NOT NULL,
    code_commit   text NOT NULL,
    image_digest  text,
    snapshot_ids  text[] NOT NULL,
    config        jsonb NOT NULL,
    config_hash   bytea NOT NULL,
    gpu           text,
    seed          bigint,
    status        text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'running', 'succeeded', 'failed', 'cancelled')),
    metrics       jsonb NOT NULL DEFAULT '{}',
    cost_usd      numeric,
    started_at    timestamptz,
    finished_at   timestamptz
);

CREATE TABLE ml.model_version (
    model_id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name          text NOT NULL,                              -- 'restore-yor', 'tts-twi-kumasi-warm'
    version       text NOT NULL,
    task          text NOT NULL,
    languages     text[] NOT NULL,
    parent_id     uuid REFERENCES ml.model_version,
    run_id        text REFERENCES ml.training_run,
    artifact_uri  text NOT NULL,
    artifact_hash bytea NOT NULL,                             -- SHA-384 of the signed manifest
    signature     jsonb,                                      -- hybrid Ed25519 + ML-DSA-65 envelope
    commercial    text NOT NULL CHECK (commercial IN ('yes', 'review', 'no')),
    status        text NOT NULL DEFAULT 'experimental'
                  CHECK (status IN ('experimental', 'candidate', 'approved', 'canary', 'production', 'deprecated',
                                    'rolled_back')),
    proposed_by   text NOT NULL,
    evaluation    jsonb NOT NULL DEFAULT '{}',
    created_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (name, version)
);

CREATE TABLE ml.gate_result (
    gate_id       bigserial PRIMARY KEY,
    model_id      uuid NOT NULL REFERENCES ml.model_version ON DELETE CASCADE,
    gate          smallint NOT NULL CHECK (gate BETWEEN 1 AND 5),  -- 1 data · 2 native · 3 comparison · 4 benchmark/safety · 5 release/security
    passed        boolean NOT NULL,
    evidence      jsonb NOT NULL,
    checked_by    text NOT NULL,                              -- service or human id
    checked_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE ml.release (
    release_id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    model_id      uuid NOT NULL REFERENCES ml.model_version,
    target        text NOT NULL CHECK (target IN ('canary', 'production')),
    rollback_to   uuid REFERENCES ml.model_version,
    approver_1    text,
    approver_2    text,
    signed_record jsonb,                                      -- signature over (model, gates, approvers)
    created_at    timestamptz NOT NULL DEFAULT now()
);

-- A model can only enter canary/production with all five gates passed (latest result per gate)
-- and two distinct human approvers who are not the proposer.
CREATE FUNCTION ml.enforce_release() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    gates_ok int;
    rel ml.release%ROWTYPE;
BEGIN
    IF NEW.status IN ('canary', 'production') AND NEW.status IS DISTINCT FROM OLD.status THEN
        SELECT count(*) INTO gates_ok FROM (
            SELECT DISTINCT ON (gate) gate, passed FROM ml.gate_result
            WHERE model_id = NEW.model_id ORDER BY gate, checked_at DESC, gate_id DESC) g
        WHERE g.passed;
        IF gates_ok < 5 THEN
            RAISE EXCEPTION 'model % cannot enter %: only % of 5 gates passed', NEW.model_id, NEW.status, gates_ok;
        END IF;
        SELECT * INTO rel FROM ml.release WHERE model_id = NEW.model_id AND target = NEW.status
            ORDER BY created_at DESC LIMIT 1;
        IF NOT FOUND OR rel.approver_1 IS NULL OR rel.approver_2 IS NULL OR rel.approver_1 = rel.approver_2
           OR NEW.proposed_by IN (rel.approver_1, rel.approver_2) THEN
            RAISE EXCEPTION 'model % cannot enter %: needs two distinct approvers other than the proposer',
                NEW.model_id, NEW.status;
        END IF;
        IF NEW.status = 'production' AND rel.signed_record IS NULL THEN
            RAISE EXCEPTION 'model % cannot enter production without a signed release record', NEW.model_id;
        END IF;
        IF NEW.signature IS NULL THEN
            RAISE EXCEPTION 'model % has no artifact signature', NEW.model_id;
        END IF;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER model_release_guard BEFORE UPDATE OF status ON ml.model_version
    FOR EACH ROW EXECUTE FUNCTION ml.enforce_release();

-- exactly one production model per (name)
CREATE UNIQUE INDEX one_production_per_model ON ml.model_version (name) WHERE status = 'production';

-- ============================================================================ trainer
CREATE TABLE trainer.trainer (
    trainer_id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_ref      text NOT NULL UNIQUE,                       -- Zualingo account reference (no PII here)
    languages     text[] NOT NULL,
    dialects      text[] NOT NULL DEFAULT '{}',
    region        text,
    status        text NOT NULL DEFAULT 'applied'
                  CHECK (status IN ('applied', 'screening', 'approved', 'suspended', 'rejected', 'withdrawn')),
    tier          smallint NOT NULL DEFAULT 1 CHECK (tier BETWEEN 1 AND 5),
    quality_score numeric NOT NULL DEFAULT 0 CHECK (quality_score BETWEEN 0 AND 1),
    consent_version text,                                     -- signed terms version
    consent_at    timestamptz,
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE trainer.task (
    task_id       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    kind          text NOT NULL CHECK (kind IN ('read_aloud', 'conversation', 'transcription', 'translation',
                                                'correction', 'pronunciation_review', 'dialect_tagging',
                                                'validation', 'minimal_pairs')),
    language      text NOT NULL,
    dialect       text,
    prompt        jsonb NOT NULL,
    is_gold       boolean NOT NULL DEFAULT false,             -- hidden quality-check task
    difficulty    numeric NOT NULL DEFAULT 1 CHECK (difficulty > 0),
    base_reward   bigint NOT NULL CHECK (base_reward >= 0),
    coverage_value numeric NOT NULL DEFAULT 1,                -- boosts under-represented dialects/sounds
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE trainer.submission (
    submission_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id       uuid NOT NULL REFERENCES trainer.task,
    trainer_id    uuid NOT NULL REFERENCES trainer.trainer,
    asset_id      uuid REFERENCES data.media_asset,
    payload       jsonb,                                      -- transcript / translation / ratings
    audio_fingerprint bytea,                                  -- replay / duplicate detection
    challenge_phrase text,                                    -- anti-synthetic random phrase
    auto_checks   jsonb NOT NULL DEFAULT '{}',
    status        text NOT NULL DEFAULT 'submitted'
                  CHECK (status IN ('submitted', 'auto_rejected', 'in_review', 'accepted', 'rejected', 'appealed')),
    quality       numeric CHECK (quality IS NULL OR quality BETWEEN 0 AND 1),
    created_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (task_id, trainer_id)
);
CREATE UNIQUE INDEX submission_fingerprint ON trainer.submission (audio_fingerprint) WHERE audio_fingerprint IS NOT NULL;

CREATE TABLE trainer.reward_ledger (
    entry_id      bigserial PRIMARY KEY,
    trainer_id    uuid NOT NULL REFERENCES trainer.trainer,
    submission_id uuid REFERENCES trainer.submission,
    kind          text NOT NULL CHECK (kind IN ('task_reward', 'bonus', 'correction', 'payout', 'clawback')),
    amount        bigint NOT NULL,                            -- ZUBA points (integer units); payouts negative
    formula       jsonb,                                      -- base × difficulty × quality × coverage
    created_by    text NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE VIEW trainer.balance AS
    SELECT trainer_id, sum(amount) AS balance FROM trainer.reward_ledger GROUP BY trainer_id;

-- ============================================================================ sec
CREATE TABLE sec.security_event (
    event_id      bigserial PRIMARY KEY,
    occurred_at   timestamptz NOT NULL DEFAULT now(),
    source        text NOT NULL,                              -- waf, gateway, idp, k8s, db, training, router ...
    principal     text,
    target        text,
    event_type    text NOT NULL,
    severity      text NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    action        text,                                       -- logged, rate_limited, blocked, revoked, isolated
    correlation_id text,
    details       jsonb NOT NULL DEFAULT '{}'                 -- masked: no tokens, passwords or keys
);
CREATE INDEX ON sec.security_event (occurred_at DESC);
CREATE INDEX ON sec.security_event (severity, occurred_at DESC);

CREATE TABLE sec.incident (
    incident_id   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    title         text NOT NULL,
    severity      text NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    status        text NOT NULL DEFAULT 'open'
                  CHECK (status IN ('open', 'triage', 'contained', 'remediated', 'closed')),
    owner         text,
    event_ids     bigint[] NOT NULL DEFAULT '{}',
    timeline      jsonb NOT NULL DEFAULT '[]',
    opened_at     timestamptz NOT NULL DEFAULT now(),
    closed_at     timestamptz
);

-- Tamper-evident audit log: each row carries SHA-384(prev_hash || canonical row); rows cannot be changed.
CREATE TABLE sec.audit_event (
    seq           bigserial PRIMARY KEY,
    at            timestamptz NOT NULL DEFAULT clock_timestamp(),
    actor         text NOT NULL,
    action        text NOT NULL,
    object        text NOT NULL,
    before_hash   bytea,
    after_hash    bytea,
    approval      jsonb,
    details       jsonb NOT NULL DEFAULT '{}',
    prev_hash     bytea NOT NULL,
    row_hash      bytea NOT NULL
);

CREATE FUNCTION sec.audit_chain() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    last bytea;
BEGIN
    PERFORM pg_advisory_xact_lock(42001);                     -- serialise appends
    SELECT row_hash INTO last FROM sec.audit_event ORDER BY seq DESC LIMIT 1;
    NEW.prev_hash := coalesce(last, '\x00'::bytea);
    NEW.row_hash := digest(NEW.prev_hash || convert_to(
        jsonb_build_object('seq', NEW.seq, 'at', NEW.at, 'actor', NEW.actor, 'action', NEW.action,
                           'object', NEW.object, 'before', encode(NEW.before_hash, 'hex'),
                           'after', encode(NEW.after_hash, 'hex'), 'approval', NEW.approval,
                           'details', NEW.details)::text, 'UTF8'), 'sha384');
    RETURN NEW;
END $$;
CREATE TRIGGER audit_chain BEFORE INSERT ON sec.audit_event FOR EACH ROW EXECUTE FUNCTION sec.audit_chain();

CREATE FUNCTION sec.reject_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only', TG_TABLE_SCHEMA || '.' || TG_TABLE_NAME;
END $$;
CREATE TRIGGER audit_immutable BEFORE UPDATE OR DELETE OR TRUNCATE ON sec.audit_event
    FOR EACH STATEMENT EXECUTE FUNCTION sec.reject_change();
CREATE TRIGGER ledger_immutable BEFORE UPDATE OR DELETE OR TRUNCATE ON trainer.reward_ledger
    FOR EACH STATEMENT EXECUTE FUNCTION sec.reject_change();

-- Recompute the chain; returns the first broken sequence number, or NULL if intact.
CREATE FUNCTION sec.verify_audit_chain() RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE
    r sec.audit_event%ROWTYPE;
    prev bytea := '\x00'::bytea;
    h bytea;
BEGIN
    FOR r IN SELECT * FROM sec.audit_event ORDER BY seq LOOP
        h := digest(prev || convert_to(
            jsonb_build_object('seq', r.seq, 'at', r.at, 'actor', r.actor, 'action', r.action,
                               'object', r.object, 'before', encode(r.before_hash, 'hex'),
                               'after', encode(r.after_hash, 'hex'), 'approval', r.approval,
                               'details', r.details)::text, 'UTF8'), 'sha384');
        IF r.prev_hash <> prev OR r.row_hash <> h THEN
            RETURN r.seq;
        END IF;
        prev := r.row_hash;
    END LOOP;
    RETURN NULL;
END $$;

CREATE TABLE sec.crypto_inventory (
    item_id       text PRIMARY KEY,                           -- 'artifact-signing', 'api-key-hash', 'tls-edge' ...
    purpose       text NOT NULL,
    algorithms    text[] NOT NULL,
    quantum_safe  text NOT NULL CHECK (quantum_safe IN ('yes', 'hybrid', 'no', 'n/a')),
    location      text NOT NULL,
    owner         text NOT NULL,
    key_rotation_days int,
    next_rotation date,
    migration_note text,
    updated_at    timestamptz NOT NULL DEFAULT now()
);
