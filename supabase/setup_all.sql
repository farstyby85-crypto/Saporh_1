-- سبوره / Saboora — إعداد كامل لمشروع Supabase
-- المشروع: rpcdbplmlfryajoonyzb
-- الصق في: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/sql/new
-- ثم Run

-- ========== 001 schema ==========
-- Sabora / صبورا — PostgreSQL schema for Supabase
-- Run this in the Supabase SQL editor (Dashboard → SQL → New query).

create extension if not exists "pgcrypto";

create table if not exists public.members (
  id text primary key,
  name text not null,
  role text not null,
  avatar_label text not null,
  points integer not null default 0,
  is_current boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.courses (
  id text primary key,
  title text not null,
  subtitle text not null,
  category text not null,
  instructor text not null,
  lessons_count integer not null default 0,
  duration_hours integer not null default 0,
  learners integer not null default 0,
  progress double precision not null default 0,
  accent integer not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.lessons (
  id text primary key,
  course_id text not null references public.courses(id) on delete cascade,
  title text not null,
  minutes integer not null default 0,
  completed boolean not null default false,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.posts (
  id text primary key,
  author_id text not null references public.members(id) on delete cascade,
  content text not null,
  time_ago text not null default '',
  likes integer not null default 0,
  comments integer not null default 0,
  tag text not null default '',
  created_at bigint not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.discussions (
  id text primary key,
  title text not null,
  body text not null,
  author_id text not null references public.members(id) on delete cascade,
  replies integer not null default 0,
  views integer not null default 0,
  category text not null default '',
  time_ago text not null default '',
  answered boolean not null default false,
  created_at bigint not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.discussion_replies (
  id text primary key,
  discussion_id text not null references public.discussions(id) on delete cascade,
  author_name text not null,
  author_avatar text not null,
  body text not null,
  created_at bigint not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists idx_courses_category on public.courses(category);
create index if not exists idx_discussions_category on public.discussions(category);
create index if not exists idx_posts_created on public.posts(created_at desc);
create index if not exists idx_lessons_course on public.lessons(course_id);

-- Demo policies below are superseded by 002_production_rls.sql for production.
-- Keep this file for fresh installs then always apply 002 before going live.
alter table public.members enable row level security;
alter table public.courses enable row level security;
alter table public.lessons enable row level security;
alter table public.posts enable row level security;
alter table public.discussions enable row level security;
alter table public.discussion_replies enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies where tablename = 'members' and policyname = 'sabora_members_all'
  ) then
    create policy sabora_members_all on public.members for all using (true) with check (true);
  end if;
  if not exists (
    select 1 from pg_policies where tablename = 'courses' and policyname = 'sabora_courses_all'
  ) then
    create policy sabora_courses_all on public.courses for all using (true) with check (true);
  end if;
  if not exists (
    select 1 from pg_policies where tablename = 'lessons' and policyname = 'sabora_lessons_all'
  ) then
    create policy sabora_lessons_all on public.lessons for all using (true) with check (true);
  end if;
  if not exists (
    select 1 from pg_policies where tablename = 'posts' and policyname = 'sabora_posts_all'
  ) then
    create policy sabora_posts_all on public.posts for all using (true) with check (true);
  end if;
  if not exists (
    select 1 from pg_policies where tablename = 'discussions' and policyname = 'sabora_discussions_all'
  ) then
    create policy sabora_discussions_all on public.discussions for all using (true) with check (true);
  end if;
  if not exists (
    select 1 from pg_policies where tablename = 'discussion_replies' and policyname = 'sabora_replies_all'
  ) then
    create policy sabora_replies_all on public.discussion_replies for all using (true) with check (true);
  end if;
end $$;

-- ========== 002 production RLS ==========
-- Production hardening: replace open anon write policies with least privilege.
-- Anon may READ catalog/community content. Writes require authenticated users.
-- Run after 001_sabora_schema.sql on your Supabase project before production launch.

alter table public.members enable row level security;
alter table public.courses enable row level security;
alter table public.lessons enable row level security;
alter table public.posts enable row level security;
alter table public.discussions enable row level security;
alter table public.discussion_replies enable row level security;

-- Drop demo "allow all" policies if they exist.
drop policy if exists sabora_members_all on public.members;
drop policy if exists sabora_courses_all on public.courses;
drop policy if exists sabora_lessons_all on public.lessons;
drop policy if exists sabora_posts_all on public.posts;
drop policy if exists sabora_discussions_all on public.discussions;
drop policy if exists sabora_replies_all on public.discussion_replies;

-- Public read (anon + authenticated)
create policy sabora_courses_select on public.courses
  for select using (true);
create policy sabora_lessons_select on public.lessons
  for select using (true);
create policy sabora_posts_select on public.posts
  for select using (true);
create policy sabora_discussions_select on public.discussions
  for select using (true);
create policy sabora_replies_select on public.discussion_replies
  for select using (true);
create policy sabora_members_select on public.members
  for select using (true);

-- Authenticated writes only
create policy sabora_courses_write on public.courses
  for all to authenticated
  using (true) with check (true);
create policy sabora_lessons_write on public.lessons
  for all to authenticated
  using (true) with check (true);
create policy sabora_posts_write on public.posts
  for all to authenticated
  using (true) with check (true);
create policy sabora_discussions_write on public.discussions
  for all to authenticated
  using (true) with check (true);
create policy sabora_replies_write on public.discussion_replies
  for all to authenticated
  using (true) with check (true);
create policy sabora_members_write on public.members
  for all to authenticated
  using (true) with check (true);

-- ========== 003 auth.uid RLS + Realtime ==========
-- Auth-scoped RLS: JWT must be present (role authenticated) and owner_id / auth_user_id = auth.uid().
-- Run after 001_sabora_schema.sql and 002_production_rls.sql.
-- Without a user JWT, clients stay anon and write sync / realtime mutations fail by design.

-- ---------------------------------------------------------------------------
-- 1) Ownership columns (UUID = auth.users.id)
-- ---------------------------------------------------------------------------
alter table public.members
  add column if not exists auth_user_id uuid unique references auth.users(id) on delete set null;

alter table public.posts
  add column if not exists owner_id uuid references auth.users(id) on delete cascade;

alter table public.discussions
  add column if not exists owner_id uuid references auth.users(id) on delete cascade;

alter table public.discussion_replies
  add column if not exists owner_id uuid references auth.users(id) on delete cascade;

create index if not exists idx_members_auth_user on public.members(auth_user_id);
create index if not exists idx_posts_owner on public.posts(owner_id);
create index if not exists idx_discussions_owner on public.discussions(owner_id);
create index if not exists idx_replies_owner on public.discussion_replies(owner_id);

-- ---------------------------------------------------------------------------
-- 2) Drop broad "any authenticated" write policies from 002
-- ---------------------------------------------------------------------------
drop policy if exists sabora_members_write on public.members;
drop policy if exists sabora_courses_write on public.courses;
drop policy if exists sabora_lessons_write on public.lessons;
drop policy if exists sabora_posts_write on public.posts;
drop policy if exists sabora_discussions_write on public.discussions;
drop policy if exists sabora_replies_write on public.discussion_replies;

-- Keep public SELECT policies from 002 if present; recreate safely.
drop policy if exists sabora_members_select on public.members;
drop policy if exists sabora_courses_select on public.courses;
drop policy if exists sabora_lessons_select on public.lessons;
drop policy if exists sabora_posts_select on public.posts;
drop policy if exists sabora_discussions_select on public.discussions;
drop policy if exists sabora_replies_select on public.discussion_replies;

-- ---------------------------------------------------------------------------
-- 3) SELECT — community / catalog readable (anon + authenticated)
-- ---------------------------------------------------------------------------
create policy sabora_members_select on public.members
  for select using (true);
create policy sabora_courses_select on public.courses
  for select using (true);
create policy sabora_lessons_select on public.lessons
  for select using (true);
create policy sabora_posts_select on public.posts
  for select using (true);
create policy sabora_discussions_select on public.discussions
  for select using (true);
create policy sabora_replies_select on public.discussion_replies
  for select using (true);

-- ---------------------------------------------------------------------------
-- 4) INSERT / UPDATE / DELETE — only rows owned by auth.uid()
-- ---------------------------------------------------------------------------

-- members: each auth user may upsert only their linked profile row
create policy sabora_members_insert on public.members
  for insert to authenticated
  with check (auth_user_id = auth.uid());

create policy sabora_members_update on public.members
  for update to authenticated
  using (auth_user_id = auth.uid())
  with check (auth_user_id = auth.uid());

create policy sabora_members_delete on public.members
  for delete to authenticated
  using (auth_user_id = auth.uid());

-- posts (text / feed content)
create policy sabora_posts_insert on public.posts
  for insert to authenticated
  with check (owner_id = auth.uid());

create policy sabora_posts_update on public.posts
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

create policy sabora_posts_delete on public.posts
  for delete to authenticated
  using (owner_id = auth.uid());

-- discussions
create policy sabora_discussions_insert on public.discussions
  for insert to authenticated
  with check (owner_id = auth.uid());

create policy sabora_discussions_update on public.discussions
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

create policy sabora_discussions_delete on public.discussions
  for delete to authenticated
  using (owner_id = auth.uid());

-- discussion replies
create policy sabora_replies_insert on public.discussion_replies
  for insert to authenticated
  with check (owner_id = auth.uid());

create policy sabora_replies_update on public.discussion_replies
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

create policy sabora_replies_delete on public.discussion_replies
  for delete to authenticated
  using (owner_id = auth.uid());

-- Catalog remains read-only from clients (seed via SQL editor / service role).
-- No authenticated write policies on courses / lessons.

-- ---------------------------------------------------------------------------
-- 5) Realtime: publish text tables (JWT required on websocket for RLS)
-- ---------------------------------------------------------------------------
do $$
begin
  begin
    alter publication supabase_realtime add table public.posts;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.discussions;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.discussion_replies;
  exception when duplicate_object then null;
  end;
end $$;
