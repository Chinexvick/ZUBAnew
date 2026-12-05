-- ZuaLingo additions. Safe to run more than once.
create table if not exists zl_photo_pages (key text primary key, data jsonb not null, at timestamptz not null default now());
create table if not exists zl_photo_stories (id text primary key, story jsonb not null, at timestamptz not null default now());
create table if not exists zl_photo_uses (id text primary key, at timestamptz not null default now());
create table if not exists zl_photo_likes (photo_id text not null, user_id bigint not null references users(id) on delete cascade, at timestamptz not null default now(), primary key (photo_id, user_id));
create table if not exists zl_photo_comments (id bigserial primary key, photo_id text not null, user_id bigint not null references users(id) on delete cascade, text text not null, created_at timestamptz not null default now());
create index if not exists zl_photo_comments_p on zl_photo_comments (photo_id, id desc);
create table if not exists zl_been (place_id text not null, user_id bigint not null references users(id) on delete cascade, at timestamptz not null default now(), primary key (place_id, user_id));
create table if not exists zl_post_been (post_id bigint not null references posts(id) on delete cascade, user_id bigint not null references users(id) on delete cascade, at timestamptz not null default now(), primary key (post_id, user_id));
create table if not exists zl_points (user_id bigint primary key references users(id) on delete cascade, balance int not null default 0 check (balance >= 0));
create table if not exists zl_point_log (id bigserial primary key, user_id bigint not null references users(id) on delete cascade, amount int not null, reason text not null, at timestamptz not null default now());
create index if not exists zl_point_log_u on zl_point_log (user_id, at desc);
create table if not exists zl_gifts (id bigserial primary key, post_id bigint not null references posts(id) on delete cascade, from_id bigint not null references users(id) on delete cascade, to_id bigint not null references users(id) on delete cascade, gift text not null, points int not null, at timestamptz not null default now());
create index if not exists zl_gifts_p on zl_gifts (post_id);
create table if not exists zl_kyc (user_id bigint primary key references users(id) on delete cascade, ref text not null unique, status text not null, updated_at timestamptz not null default now());
create table if not exists zl_payments (reference text primary key, charge_id text unique, user_id bigint not null references users(id) on delete cascade, for_user_id bigint not null references users(id) on delete cascade, plan text not null, usd numeric not null, status text not null, created_at timestamptz not null default now(), paid_at timestamptz);
