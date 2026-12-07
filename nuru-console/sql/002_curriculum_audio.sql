-- Curriculum + pre-generated audio (spec §3, §4.4, §6). Backward compatible: only creates.
-- Stable text IDs everywhere, e.g. swa.A0.u1.l2.s05. Content versions are integers.

create table if not exists languages (
  id text primary key,                      -- ISO 639-3, e.g. swa
  name text not null,
  language_code text not null,              -- provider code, e.g. sw
  script text not null default 'Latin',
  dialects jsonb not null default '[]',
  enabled boolean not null default false,
  proficiency_framework text not null default 'CEFR-adapted',
  -- capability registry (§6): never one generic "supported" flag
  stt_supported boolean not null default false,
  tts_supported boolean not null default false,
  tts_model text,                           -- eleven_v4 / eleven_v3 / null
  live_supported boolean not null default false,
  approved_voice_ids text[] not null default '{}',
  dialect_variants jsonb not null default '[]',
  quality_status text not null default 'experimental' check (quality_status in ('experimental','beta','approved','disabled')),
  last_tested_at timestamptz,
  notes text not null default ''
);

create table if not exists voices (
  id text not null,                         -- slot: nuru_female_01 ... (one row per slot per language)
  display_name text not null,
  gender_presentation text not null check (gender_presentation in ('female','male')),
  provider text not null default 'elevenlabs',
  provider_voice_id text not null,
  supported_languages text[] not null default '{}',
  status text not null default 'candidate' check (status in ('candidate','approved','unavailable','disabled')),
  sample_asset_id text,
  -- voices differ per language: the slot nuru_female_01 maps to a provider voice per language
  language_id text not null references languages(id),
  native_speaker boolean not null default false,
  primary key (id, language_id)
);

create table if not exists courses (
  id text primary key,                      -- swa.A0
  language_id text not null references languages(id),
  level text not null check (level in ('A0','A1','A2','B1','B2','C1','C2')),
  title text not null,
  description text not null,
  outcomes jsonb not null default '[]',
  prerequisites jsonb not null default '[]',
  estimated_hours numeric,
  vocabulary_scope jsonb not null default '[]',
  grammar_scope jsonb not null default '[]',
  assessment_criteria jsonb not null default '[]',
  version int not null default 1,
  publish_status text not null default 'draft' check (publish_status in ('draft','in_review','approved','published','retired')),
  unique (language_id, level)
);

create table if not exists units (
  id text primary key,                      -- swa.A0.u1
  course_id text not null references courses(id) on delete cascade,
  order_index int not null,
  title text not null,
  outcomes jsonb not null default '[]',
  unique (course_id, order_index)
);

create table if not exists lessons (
  id text primary key,                      -- swa.A0.u1.l1 (l0 = unit review/checkpoint)
  unit_id text not null references units(id) on delete cascade,
  order_index int not null,
  title text not null,
  objectives jsonb not null default '[]',
  content_json jsonb not null,
  version int not null default 1,
  publish_status text not null default 'draft' check (publish_status in ('draft','in_review','approved','published','retired')),
  audio_ready boolean not null default false,   -- §4.2 step 7: true only when every required approved asset exists
  authored_by text not null default 'ai-draft',  -- ai-draft | human
  reviewed_by text,
  reviewed_at timestamptz,
  unique (unit_id, order_index)
);

create table if not exists lesson_segments (
  id text primary key,                      -- swa.A0.u1.l1.s01
  lesson_id text not null references lessons(id) on delete cascade,
  order_index int not null,
  segment_type text not null check (segment_type in ('vocab','expression','example','dialogue','listening','instruction')),
  source_text text not null,
  translation text not null default '',
  literal text not null default '',
  pronunciation_note text not null default '',
  speaker text,                             -- A/B for dialogue lines
  spoken boolean not null default true,     -- false = text only, no audio needed
  content_hash text not null,               -- sha256(language|normalised source_text); reuse across lessons (§4.3)
  content_version int not null default 1,
  unique (lesson_id, order_index)
);
create index if not exists lesson_segments_hash on lesson_segments(content_hash);

create table if not exists audio_assets (
  id text primary key,                      -- sha256(content_hash|voice|model|settings)
  content_hash text not null,               -- audio is keyed by what is spoken, so identical phrases are generated once
  voice_id text not null,
  language_id text not null references languages(id),
  provider text not null default 'elevenlabs',
  provider_model text not null,
  settings jsonb not null default '{}',
  storage_key text,
  format text not null default 'mp3_44100_128',
  duration_ms int,
  bytes int,
  checksum text,                            -- sha256 of the file
  content_version int not null default 1,
  status text not null default 'pending' check (status in ('pending','generating','generated','failed','flagged','approved','rejected')),
  validation jsonb not null default '{}',
  provenance jsonb not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (content_hash, voice_id, provider_model)
);
create index if not exists audio_assets_status on audio_assets(status);

create table if not exists exercises (
  id text primary key,
  lesson_id text not null references lessons(id) on delete cascade,
  order_index int not null default 0,
  type text not null check (type in ('listen_select','listen_type','match','order','fill_gap','translate','comprehension','speak')),
  prompt_json jsonb not null,
  answer_key jsonb not null,
  explanation text not null default ''
);

create table if not exists assessments (
  id text primary key,                      -- swa.placement or swa.A1.final
  language_id text not null references languages(id),
  course_id text references courses(id),
  level text,
  kind text not null check (kind in ('placement','unit_checkpoint','course_final')),
  assessment_json jsonb not null,
  scoring_rules jsonb not null
);

create table if not exists user_language_progress (
  user_id text not null,                    -- Zualingo user id (lives in the app database)
  language_id text not null references languages(id),
  selected_level text,
  placement_score numeric,
  current_course text references courses(id),
  progress jsonb not null default '{}',
  updated_at timestamptz not null default now(),
  primary key (user_id, language_id)
);

create table if not exists lesson_attempts (
  id bigserial primary key,
  user_id text not null,
  lesson_id text not null references lessons(id),
  scores jsonb not null,
  completed_at timestamptz not null default now(),
  review_due_at timestamptz
);
create index if not exists lesson_attempts_user on lesson_attempts(user_id, lesson_id);

create table if not exists audio_manifests (
  id text primary key,                      -- e.g. swa.A0@v1:2026-12-07
  scope jsonb not null,                     -- {language, courses, voices, model}
  items int not null,
  unique_items int not null,
  characters int not null,
  cost_estimate jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists audio_generation_jobs (
  id bigserial primary key,
  manifest_id text not null references audio_manifests(id),
  asset_id text not null references audio_assets(id),
  status text not null default 'queued' check (status in ('queued','running','done','failed','dead')),
  attempts int not null default 0,
  error text,
  cost_estimate numeric,
  next_attempt_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (manifest_id, asset_id)            -- idempotent: re-running a manifest never duplicates jobs
);
create index if not exists audio_jobs_queue on audio_generation_jobs(status, next_attempt_at);
