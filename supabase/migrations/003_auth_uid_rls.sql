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
