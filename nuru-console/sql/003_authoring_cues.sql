-- Lesson authoring queue, factory switches and live-conversation cues (spec §5.2, §10). Create only.
create table if not exists authored_content (
  course_id text not null references courses(id) on delete cascade,
  unit_index int not null,
  lesson_index int not null,
  content jsonb not null,
  model text not null,
  created_at timestamptz not null default now(),
  primary key (course_id, unit_index, lesson_index)
);
create table if not exists authoring_jobs (
  id bigserial primary key,
  course_id text not null references courses(id) on delete cascade,
  unit_index int not null,
  status text not null default 'queued' check (status in ('queued','running','done','failed','dead')),
  attempts int not null default 0,
  error text,
  next_attempt_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (course_id, unit_index)
);
create index if not exists authoring_jobs_queue on authoring_jobs(status, next_attempt_at);
-- paused: kill switch for background work; auto_approve: owner decision to publish generated content.
create table if not exists factory_state (key text primary key, value jsonb not null, updated_at timestamptz not null default now());
insert into factory_state (key, value) values ('paused', 'false'), ('auto_approve', 'true'), ('pause_reason', '""') on conflict (key) do nothing;
-- Short, natural acknowledgements per language (pre-generated audio). Used sparingly by the live gateway,
-- never as a loop to hide delays.
create table if not exists conversation_cues (
  id text primary key,
  language_id text not null references languages(id),
  category text not null check (category in ('acknowledge','thinking','empathy','encourage','clarify','celebrate')),
  source_text text not null,
  translation text not null default '',
  content_hash text not null,
  approved boolean not null default false,
  created_at timestamptz not null default now(),
  unique (language_id, content_hash)
);
