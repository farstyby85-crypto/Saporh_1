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

-- Enable RLS without open policies. Prefer running supabase/setup_all.sql
-- (or 002 + 003) before any client traffic — tables stay locked until policies exist.
alter table public.members enable row level security;
alter table public.courses enable row level security;
alter table public.lessons enable row level security;
alter table public.posts enable row level security;
alter table public.discussions enable row level security;
alter table public.discussion_replies enable row level security;

-- Drop legacy open demo policies if this file is re-applied on an old project.
drop policy if exists sabora_members_all on public.members;
drop policy if exists sabora_courses_all on public.courses;
drop policy if exists sabora_lessons_all on public.lessons;
drop policy if exists sabora_posts_all on public.posts;
drop policy if exists sabora_discussions_all on public.discussions;
drop policy if exists sabora_replies_all on public.discussion_replies;
