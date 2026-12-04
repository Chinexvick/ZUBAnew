-- Least-privilege database roles: the permission matrix of the architecture briefs, enforced by Postgres.
--   research   reads its sources, writes ONLY to quarantine; no models, no keys, no trainer/finance data
--   ingest     moves assets between quarantine/clean/rejected; writes hypotheses
--   reviewer   reads assets/lexicon, writes reviews and lexicon status
--   training   reads approved snapshots + reviewed assets, writes training runs and experimental models
--   gatekeeper writes gate results (automated gates); cannot approve releases
--   deployer   promotes models (subject to ml.enforce_release) and writes releases
--   api        production inference: reads approved models, keys (hash lookup) and writes usage
--   trainer_svc trainer programme: tasks, submissions, ledger inserts
--   auditor    read-only on sec
-- Every role can append to the audit log and security events; nobody can alter them.

DO $$
DECLARE r text;
BEGIN
    FOREACH r IN ARRAY ARRAY['nuru_research', 'nuru_ingest', 'nuru_reviewer', 'nuru_training', 'nuru_gatekeeper',
                             'nuru_deployer', 'nuru_api', 'nuru_trainer_svc', 'nuru_auditor'] LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', r);
        END IF;
    END LOOP;
END $$;

REVOKE ALL ON ALL TABLES IN SCHEMA control, data, ml, trainer, sec FROM PUBLIC;
GRANT USAGE ON SCHEMA control, data, ml, trainer, sec TO
    nuru_research, nuru_ingest, nuru_reviewer, nuru_training, nuru_gatekeeper, nuru_deployer, nuru_api,
    nuru_trainer_svc, nuru_auditor;

-- everyone: append-only audit + security events
GRANT INSERT ON sec.audit_event, sec.security_event TO
    nuru_research, nuru_ingest, nuru_reviewer, nuru_training, nuru_gatekeeper, nuru_deployer, nuru_api, nuru_trainer_svc;
GRANT USAGE ON SEQUENCE sec.audit_event_seq_seq, sec.security_event_event_id_seq TO
    nuru_research, nuru_ingest, nuru_reviewer, nuru_training, nuru_gatekeeper, nuru_deployer, nuru_api, nuru_trainer_svc;

-- research: quarantine only (row-level security limits it to zone='quarantine')
GRANT SELECT ON data.source TO nuru_research;
GRANT SELECT, INSERT ON data.media_asset TO nuru_research;
GRANT INSERT ON data.transcript_hypothesis TO nuru_research;
GRANT USAGE ON SEQUENCE data.transcript_hypothesis_hypothesis_id_seq TO nuru_research;
GRANT INSERT ON data.lexicon_entry TO nuru_research;
ALTER TABLE data.media_asset ENABLE ROW LEVEL SECURITY;
CREATE POLICY research_quarantine_only ON data.media_asset TO nuru_research
    USING (zone = 'quarantine') WITH CHECK (zone = 'quarantine');
CREATE POLICY everyone_else ON data.media_asset TO nuru_ingest, nuru_reviewer, nuru_training USING (true) WITH CHECK (true);
ALTER TABLE data.lexicon_entry ENABLE ROW LEVEL SECURITY;
CREATE POLICY research_detected_only ON data.lexicon_entry TO nuru_research
    USING (status = 'detected') WITH CHECK (status = 'detected');
CREATE POLICY lexicon_others ON data.lexicon_entry TO nuru_reviewer, nuru_api, nuru_training USING (true) WITH CHECK (true);

-- ingest
GRANT SELECT, INSERT, UPDATE ON data.media_asset TO nuru_ingest;
GRANT SELECT, INSERT ON data.transcript_hypothesis, data.source TO nuru_ingest;
GRANT USAGE ON SEQUENCE data.transcript_hypothesis_hypothesis_id_seq TO nuru_ingest;

-- reviewer
GRANT SELECT ON data.media_asset, data.transcript_hypothesis TO nuru_reviewer;
GRANT SELECT, INSERT, UPDATE ON data.lexicon_entry TO nuru_reviewer;
GRANT SELECT, INSERT ON data.review TO nuru_reviewer;
GRANT USAGE ON SEQUENCE data.review_review_id_seq TO nuru_reviewer;

-- training
GRANT SELECT ON data.dataset_snapshot, data.media_asset, data.transcript_hypothesis, data.review TO nuru_training;
GRANT INSERT ON data.dataset_snapshot TO nuru_training;
GRANT SELECT, INSERT, UPDATE ON ml.training_run TO nuru_training;
GRANT SELECT, INSERT ON ml.model_version TO nuru_training;           -- new models start 'experimental'
GRANT UPDATE (status, evaluation) ON ml.model_version TO nuru_training;
ALTER TABLE ml.model_version ENABLE ROW LEVEL SECURITY;
CREATE POLICY training_pre_release ON ml.model_version TO nuru_training
    USING (true) WITH CHECK (status IN ('experimental', 'candidate'));
CREATE POLICY deployer_all ON ml.model_version TO nuru_deployer, nuru_gatekeeper USING (true) WITH CHECK (true);
CREATE POLICY api_approved_only ON ml.model_version TO nuru_api USING (status IN ('canary', 'production'));

-- gatekeeper (automated gates 1, 3, 4, 5; gate 2 evidence comes from native reviews)
GRANT SELECT ON ml.model_version, ml.training_run, data.dataset_snapshot, data.review TO nuru_gatekeeper;
GRANT INSERT, SELECT ON ml.gate_result TO nuru_gatekeeper;
GRANT USAGE ON SEQUENCE ml.gate_result_gate_id_seq TO nuru_gatekeeper;

-- deployer
GRANT SELECT ON ml.gate_result, ml.training_run TO nuru_deployer;
GRANT SELECT, UPDATE (status, signature) ON ml.model_version TO nuru_deployer;
GRANT SELECT, INSERT, UPDATE ON ml.release TO nuru_deployer;

-- production API
GRANT SELECT ON ml.model_version TO nuru_api;
GRANT SELECT (key_id, project_id, prefix, key_hash, scopes, credit_limit, expires_at, revoked_at) ON control.api_key TO nuru_api;
GRANT UPDATE (last_used_at) ON control.api_key TO nuru_api;
GRANT SELECT ON control.project, control.organization TO nuru_api;
GRANT INSERT ON control.usage_event TO nuru_api;
GRANT USAGE ON SEQUENCE control.usage_event_usage_id_seq TO nuru_api;
GRANT SELECT ON data.lexicon_entry TO nuru_api;                     -- RLS above: published entries via app filter

-- trainer service
GRANT SELECT, INSERT, UPDATE ON trainer.trainer, trainer.task, trainer.submission TO nuru_trainer_svc;
GRANT INSERT, SELECT ON trainer.reward_ledger TO nuru_trainer_svc;
GRANT USAGE ON SEQUENCE trainer.reward_ledger_entry_id_seq TO nuru_trainer_svc;
GRANT SELECT ON trainer.balance TO nuru_trainer_svc;
GRANT INSERT ON data.media_asset TO nuru_trainer_svc;
CREATE POLICY trainer_quarantine ON data.media_asset TO nuru_trainer_svc
    USING (zone = 'quarantine') WITH CHECK (zone = 'quarantine');

-- auditor
GRANT SELECT ON ALL TABLES IN SCHEMA sec TO nuru_auditor;
GRANT EXECUTE ON FUNCTION sec.verify_audit_chain() TO nuru_auditor;
