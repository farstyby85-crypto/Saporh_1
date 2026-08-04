-- Production RLS step 1: public SELECT + drop any remaining open policies.
-- Writes are NOT granted here — apply 003_auth_uid_rls.sql (or setup_all.sql)
-- for ownership-scoped INSERT/UPDATE/DELETE via auth.uid().

alter table public.members enable row level security;
alter table public.courses enable row level security;
alter table public.lessons enable row level security;
alter table public.posts enable row level security;
alter table public.discussions enable row level security;
alter table public.discussion_replies enable row level security;

-- Drop demo / overly broad policies if they exist.
drop policy if exists sabora_members_all on public.members;
drop policy if exists sabora_courses_all on public.courses;
drop policy if exists sabora_lessons_all on public.lessons;
drop policy if exists sabora_posts_all on public.posts;
drop policy if exists sabora_discussions_all on public.discussions;
drop policy if exists sabora_replies_all on public.discussion_replies;
drop policy if exists sabora_members_write on public.members;
drop policy if exists sabora_courses_write on public.courses;
drop policy if exists sabora_lessons_write on public.lessons;
drop policy if exists sabora_posts_write on public.posts;
drop policy if exists sabora_discussions_write on public.discussions;
drop policy if exists sabora_replies_write on public.discussion_replies;

drop policy if exists sabora_members_select on public.members;
drop policy if exists sabora_courses_select on public.courses;
drop policy if exists sabora_lessons_select on public.lessons;
drop policy if exists sabora_posts_select on public.posts;
drop policy if exists sabora_discussions_select on public.discussions;
drop policy if exists sabora_replies_select on public.discussion_replies;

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

-- Intentionally no write policies here. Continue with 003_auth_uid_rls.sql.
