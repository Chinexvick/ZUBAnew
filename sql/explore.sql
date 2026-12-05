create table if not exists zl_foods (
  id text primary key, name text not null, country text not null, people text not null default '', kind text not null default '',
  photo jsonb, story jsonb, created_at timestamptz not null default now()
);
create table if not exists zl_place_meta (
  place_id text primary key, photo jsonb, story jsonb, state text not null default 'new', tried_at timestamptz
);
create table if not exists zl_videos (
  yt text primary key, title text not null, channel text not null default '', views bigint not null default 0, dur int not null default 0,
  ago text not null default '', cat text not null, ref text not null default '', created_at timestamptz not null default now()
);
create index if not exists zl_videos_cat on zl_videos (cat, ref);
create table if not exists zl_tribes (
  id text primary key, name text not null, region text not null default '', countries text not null default '', photo jsonb, story jsonb
);
grant select, insert, update, delete on zl_foods, zl_place_meta, zl_videos, zl_tribes to afrit_app;
