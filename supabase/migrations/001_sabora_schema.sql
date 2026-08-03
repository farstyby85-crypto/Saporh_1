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
