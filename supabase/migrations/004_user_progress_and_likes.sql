-- Per-user course/lesson progress + post likes (owned by auth.uid()).
-- Catalog courses/lessons stay read-only from clients; progress lives here.

-- ---------------------------------------------------------------------------
-- 1) Tables
-- ---------------------------------------------------------------------------
create table if not exists public.user_course_progress (
  id text primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  course_id text not null references public.courses(id) on delete cascade,
  progress double precision not null default 0
    check (progress >= 0 and progress <= 1),
  updated_at timestamptz not null default now(),
  unique (owner_id, course_id)
);

create table if not exists public.user_lesson_progress (
  id text primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  lesson_id text not null references public.lessons(id) on delete cascade,
  course_id text not null references public.courses(id) on delete cascade,
  completed boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (owner_id, lesson_id)
);

create table if not exists public.post_likes (
  id text primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  post_id text not null references public.posts(id) on delete cascade,
  created_at bigint not null default 0,
  unique (owner_id, post_id)
);

create index if not exists idx_ucp_owner on public.user_course_progress(owner_id);
create index if not exists idx_ulp_owner on public.user_lesson_progress(owner_id);
create index if not exists idx_post_likes_post on public.post_likes(post_id);
create index if not exists idx_post_likes_owner on public.post_likes(owner_id);

alter table public.user_course_progress enable row level security;
alter table public.user_lesson_progress enable row level security;
alter table public.post_likes enable row level security;

-- ---------------------------------------------------------------------------
-- 2) RLS — owner can read/write own rows; post_likes readable by all
-- ---------------------------------------------------------------------------
drop policy if exists sabora_ucp_select on public.user_course_progress;
drop policy if exists sabora_ucp_insert on public.user_course_progress;
drop policy if exists sabora_ucp_update on public.user_course_progress;
drop policy if exists sabora_ucp_delete on public.user_course_progress;

create policy sabora_ucp_select on public.user_course_progress
  for select to authenticated
  using (owner_id = auth.uid());
create policy sabora_ucp_insert on public.user_course_progress
  for insert to authenticated
  with check (owner_id = auth.uid());
create policy sabora_ucp_update on public.user_course_progress
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());
create policy sabora_ucp_delete on public.user_course_progress
  for delete to authenticated
  using (owner_id = auth.uid());

drop policy if exists sabora_ulp_select on public.user_lesson_progress;
drop policy if exists sabora_ulp_insert on public.user_lesson_progress;
drop policy if exists sabora_ulp_update on public.user_lesson_progress;
drop policy if exists sabora_ulp_delete on public.user_lesson_progress;

create policy sabora_ulp_select on public.user_lesson_progress
  for select to authenticated
  using (owner_id = auth.uid());
create policy sabora_ulp_insert on public.user_lesson_progress
  for insert to authenticated
  with check (owner_id = auth.uid());
create policy sabora_ulp_update on public.user_lesson_progress
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());
create policy sabora_ulp_delete on public.user_lesson_progress
  for delete to authenticated
  using (owner_id = auth.uid());

drop policy if exists sabora_post_likes_select on public.post_likes;
drop policy if exists sabora_post_likes_insert on public.post_likes;
drop policy if exists sabora_post_likes_delete on public.post_likes;

create policy sabora_post_likes_select on public.post_likes
  for select using (true);
create policy sabora_post_likes_insert on public.post_likes
  for insert to authenticated
  with check (owner_id = auth.uid());
create policy sabora_post_likes_delete on public.post_likes
  for delete to authenticated
  using (owner_id = auth.uid());

-- Keep posts.likes roughly in sync when a like row is inserted/deleted.
create or replace function public.sabora_bump_post_likes()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    update public.posts set likes = likes + 1, updated_at = now()
      where id = new.post_id;
    return new;
  elsif tg_op = 'DELETE' then
    update public.posts set likes = greatest(likes - 1, 0), updated_at = now()
      where id = old.post_id;
    return old;
  end if;
  return null;
end;
$$;

drop trigger if exists trg_post_likes_bump on public.post_likes;
create trigger trg_post_likes_bump
  after insert or delete on public.post_likes
  for each row execute function public.sabora_bump_post_likes();

do $$
begin
  begin
    alter publication supabase_realtime add table public.post_likes;
  exception when duplicate_object then null;
  end;
end $$;
