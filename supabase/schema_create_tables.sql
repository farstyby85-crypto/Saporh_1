-- ============================================================================
-- سبوره / Saboora — مخطط PostgreSQL كامل (CREATE TABLE)
-- جاهز للصق في Supabase SQL Editor ثم Run
--
-- المصدر: lib/database/app_database.dart + supabase/migrations/*
-- الجداول: members, courses, lessons, posts, discussions, discussion_replies
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ---------------------------------------------------------------------------
-- 1) الأعضاء (members)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.members (
  id              text        NOT NULL,
  name            text        NOT NULL,
  role            text        NOT NULL,
  avatar_label    text        NOT NULL,
  points          integer     NOT NULL DEFAULT 0,
  is_current      boolean     NOT NULL DEFAULT false,
  auth_user_id    uuid        NULL,
  updated_at      timestamptz NOT NULL DEFAULT now(),

  CONSTRAINT members_pkey PRIMARY KEY (id),
  CONSTRAINT members_auth_user_id_key UNIQUE (auth_user_id),
  CONSTRAINT members_auth_user_id_fkey
    FOREIGN KEY (auth_user_id)
    REFERENCES auth.users (id)
    ON DELETE SET NULL
);

-- ---------------------------------------------------------------------------
-- 2) الدورات (courses)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.courses (
  id              text             NOT NULL,
  title           text             NOT NULL,
  subtitle        text             NOT NULL,
  category        text             NOT NULL,
  instructor      text             NOT NULL,
  lessons_count   integer          NOT NULL DEFAULT 0,
  duration_hours  integer          NOT NULL DEFAULT 0,
  learners        integer          NOT NULL DEFAULT 0,
  progress        double precision NOT NULL DEFAULT 0,
  accent          integer          NOT NULL DEFAULT 0,
  updated_at      timestamptz      NOT NULL DEFAULT now(),

  CONSTRAINT courses_pkey PRIMARY KEY (id)
);

-- ---------------------------------------------------------------------------
-- 3) الدروس (lessons) → courses
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.lessons (
  id              text        NOT NULL,
  course_id       text        NOT NULL,
  title           text        NOT NULL,
  minutes         integer     NOT NULL DEFAULT 0,
  completed       boolean     NOT NULL DEFAULT false,
  sort_order      integer     NOT NULL DEFAULT 0,
  updated_at      timestamptz NOT NULL DEFAULT now(),

  CONSTRAINT lessons_pkey PRIMARY KEY (id),
  CONSTRAINT lessons_course_id_fkey
    FOREIGN KEY (course_id)
    REFERENCES public.courses (id)
    ON DELETE CASCADE
);

-- ---------------------------------------------------------------------------
-- 4) المنشورات (posts) → members + auth.users
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.posts (
  id              text        NOT NULL,
  author_id       text        NOT NULL,
  content         text        NOT NULL,
  time_ago        text        NOT NULL DEFAULT '',
  likes           integer     NOT NULL DEFAULT 0,
  comments        integer     NOT NULL DEFAULT 0,
  tag             text        NOT NULL DEFAULT '',
  created_at      bigint      NOT NULL DEFAULT 0,
  owner_id        uuid        NULL,
  updated_at      timestamptz NOT NULL DEFAULT now(),

  CONSTRAINT posts_pkey PRIMARY KEY (id),
  CONSTRAINT posts_author_id_fkey
    FOREIGN KEY (author_id)
    REFERENCES public.members (id)
    ON DELETE CASCADE,
  CONSTRAINT posts_owner_id_fkey
    FOREIGN KEY (owner_id)
    REFERENCES auth.users (id)
    ON DELETE CASCADE
);

-- ---------------------------------------------------------------------------
-- 5) النقاشات (discussions) → members + auth.users
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.discussions (
  id              text        NOT NULL,
  title           text        NOT NULL,
  body            text        NOT NULL,
  author_id       text        NOT NULL,
  replies         integer     NOT NULL DEFAULT 0,
  views           integer     NOT NULL DEFAULT 0,
  category        text        NOT NULL DEFAULT '',
  time_ago        text        NOT NULL DEFAULT '',
  answered        boolean     NOT NULL DEFAULT false,
  created_at      bigint      NOT NULL DEFAULT 0,
  owner_id        uuid        NULL,
  updated_at      timestamptz NOT NULL DEFAULT now(),

  CONSTRAINT discussions_pkey PRIMARY KEY (id),
  CONSTRAINT discussions_author_id_fkey
    FOREIGN KEY (author_id)
    REFERENCES public.members (id)
    ON DELETE CASCADE,
  CONSTRAINT discussions_owner_id_fkey
    FOREIGN KEY (owner_id)
    REFERENCES auth.users (id)
    ON DELETE CASCADE
);

-- ---------------------------------------------------------------------------
-- 6) ردود النقاش (discussion_replies) → discussions + auth.users
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.discussion_replies (
  id              text        NOT NULL,
  discussion_id   text        NOT NULL,
  author_name     text        NOT NULL,
  author_avatar   text        NOT NULL,
  body            text        NOT NULL,
  created_at      bigint      NOT NULL DEFAULT 0,
  owner_id        uuid        NULL,
  updated_at      timestamptz NOT NULL DEFAULT now(),

  CONSTRAINT discussion_replies_pkey PRIMARY KEY (id),
  CONSTRAINT discussion_replies_discussion_id_fkey
    FOREIGN KEY (discussion_id)
    REFERENCES public.discussions (id)
    ON DELETE CASCADE,
  CONSTRAINT discussion_replies_owner_id_fkey
    FOREIGN KEY (owner_id)
    REFERENCES auth.users (id)
    ON DELETE CASCADE
);

-- ---------------------------------------------------------------------------
-- فهارس مساعدة
-- ---------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_courses_category
  ON public.courses (category);

CREATE INDEX IF NOT EXISTS idx_lessons_course
  ON public.lessons (course_id);

CREATE INDEX IF NOT EXISTS idx_posts_created
  ON public.posts (created_at DESC);

CREATE INDEX IF NOT EXISTS idx_posts_owner
  ON public.posts (owner_id);

CREATE INDEX IF NOT EXISTS idx_discussions_category
  ON public.discussions (category);

CREATE INDEX IF NOT EXISTS idx_discussions_owner
  ON public.discussions (owner_id);

CREATE INDEX IF NOT EXISTS idx_replies_owner
  ON public.discussion_replies (owner_id);

CREATE INDEX IF NOT EXISTS idx_members_auth_user
  ON public.members (auth_user_id);

-- ---------------------------------------------------------------------------
-- ملخص العلاقات (Foreign Keys)
-- ---------------------------------------------------------------------------
-- lessons.course_id              → courses.id          (ON DELETE CASCADE)
-- posts.author_id                → members.id          (ON DELETE CASCADE)
-- posts.owner_id                 → auth.users.id       (ON DELETE CASCADE)
-- discussions.author_id          → members.id          (ON DELETE CASCADE)
-- discussions.owner_id           → auth.users.id       (ON DELETE CASCADE)
-- discussion_replies.discussion_id → discussions.id    (ON DELETE CASCADE)
-- discussion_replies.owner_id    → auth.users.id       (ON DELETE CASCADE)
-- members.auth_user_id           → auth.users.id       (ON DELETE SET NULL)
--
-- ملاحظة: جدول sync_state محلي فقط (SQLite) ولا يُنقل إلى Supabase.
-- للـ RLS والمزامنة: نفّذ أيضاً 002_production_rls.sql ثم 003_auth_uid_rls.sql
-- أو استخدم supabase/setup_all.sql للإعداد الكامل.
