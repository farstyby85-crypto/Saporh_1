-- ============================================================================
-- سبوره / Saboora — إعداد كامل لمشروع Supabase (مرة واحدة)
-- المشروع: rpcdbplmlfryajoonyzb
-- الصق في: https://supabase.com/dashboard/project/rpcdbplmlfryajoonyzb/sql/new
-- ثم Run
--
-- يشمل: CREATE TABLE + PK/FK + فهارس + RLS (auth.uid) + Realtime
-- المصدر: lib/database/app_database.dart + supabase/migrations/*
-- آمن لإعادة التشغيل (idempotent قدر الإمكان)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ========== 1) الجداول ==========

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

-- أعمدة الملكية لمشاريع أُنشئت قبل تضمينها في CREATE TABLE
ALTER TABLE public.members
  ADD COLUMN IF NOT EXISTS auth_user_id uuid;

ALTER TABLE public.posts
  ADD COLUMN IF NOT EXISTS owner_id uuid;

ALTER TABLE public.discussions
  ADD COLUMN IF NOT EXISTS owner_id uuid;

ALTER TABLE public.discussion_replies
  ADD COLUMN IF NOT EXISTS owner_id uuid;

-- قيود FK/UNIQUE للأعمدة المضافة لاحقاً (تتجاهل إن وُجدت مسبقاً)
DO $$
BEGIN
  BEGIN
    ALTER TABLE public.members
      ADD CONSTRAINT members_auth_user_id_fkey
      FOREIGN KEY (auth_user_id) REFERENCES auth.users (id) ON DELETE SET NULL;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;

  BEGIN
    ALTER TABLE public.members
      ADD CONSTRAINT members_auth_user_id_key UNIQUE (auth_user_id);
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;

  BEGIN
    ALTER TABLE public.posts
      ADD CONSTRAINT posts_owner_id_fkey
      FOREIGN KEY (owner_id) REFERENCES auth.users (id) ON DELETE CASCADE;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;

  BEGIN
    ALTER TABLE public.discussions
      ADD CONSTRAINT discussions_owner_id_fkey
      FOREIGN KEY (owner_id) REFERENCES auth.users (id) ON DELETE CASCADE;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;

  BEGIN
    ALTER TABLE public.discussion_replies
      ADD CONSTRAINT discussion_replies_owner_id_fkey
      FOREIGN KEY (owner_id) REFERENCES auth.users (id) ON DELETE CASCADE;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
END $$;

-- ========== 2) الفهارس ==========

CREATE INDEX IF NOT EXISTS idx_courses_category ON public.courses (category);
CREATE INDEX IF NOT EXISTS idx_lessons_course ON public.lessons (course_id);
CREATE INDEX IF NOT EXISTS idx_posts_created ON public.posts (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_posts_owner ON public.posts (owner_id);
CREATE INDEX IF NOT EXISTS idx_discussions_category ON public.discussions (category);
CREATE INDEX IF NOT EXISTS idx_discussions_owner ON public.discussions (owner_id);
CREATE INDEX IF NOT EXISTS idx_replies_owner ON public.discussion_replies (owner_id);
CREATE INDEX IF NOT EXISTS idx_members_auth_user ON public.members (auth_user_id);

-- ========== 3) تفعيل RLS ==========

ALTER TABLE public.members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lessons ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.discussions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.discussion_replies ENABLE ROW LEVEL SECURITY;

-- ========== 4) إزالة السياسات القديمة / التجريبية ==========

DROP POLICY IF EXISTS sabora_members_all ON public.members;
DROP POLICY IF EXISTS sabora_courses_all ON public.courses;
DROP POLICY IF EXISTS sabora_lessons_all ON public.lessons;
DROP POLICY IF EXISTS sabora_posts_all ON public.posts;
DROP POLICY IF EXISTS sabora_discussions_all ON public.discussions;
DROP POLICY IF EXISTS sabora_replies_all ON public.discussion_replies;

DROP POLICY IF EXISTS sabora_members_write ON public.members;
DROP POLICY IF EXISTS sabora_courses_write ON public.courses;
DROP POLICY IF EXISTS sabora_lessons_write ON public.lessons;
DROP POLICY IF EXISTS sabora_posts_write ON public.posts;
DROP POLICY IF EXISTS sabora_discussions_write ON public.discussions;
DROP POLICY IF EXISTS sabora_replies_write ON public.discussion_replies;

DROP POLICY IF EXISTS sabora_members_select ON public.members;
DROP POLICY IF EXISTS sabora_courses_select ON public.courses;
DROP POLICY IF EXISTS sabora_lessons_select ON public.lessons;
DROP POLICY IF EXISTS sabora_posts_select ON public.posts;
DROP POLICY IF EXISTS sabora_discussions_select ON public.discussions;
DROP POLICY IF EXISTS sabora_replies_select ON public.discussion_replies;

DROP POLICY IF EXISTS sabora_members_insert ON public.members;
DROP POLICY IF EXISTS sabora_members_update ON public.members;
DROP POLICY IF EXISTS sabora_members_delete ON public.members;
DROP POLICY IF EXISTS sabora_posts_insert ON public.posts;
DROP POLICY IF EXISTS sabora_posts_update ON public.posts;
DROP POLICY IF EXISTS sabora_posts_delete ON public.posts;
DROP POLICY IF EXISTS sabora_discussions_insert ON public.discussions;
DROP POLICY IF EXISTS sabora_discussions_update ON public.discussions;
DROP POLICY IF EXISTS sabora_discussions_delete ON public.discussions;
DROP POLICY IF EXISTS sabora_replies_insert ON public.discussion_replies;
DROP POLICY IF EXISTS sabora_replies_update ON public.discussion_replies;
DROP POLICY IF EXISTS sabora_replies_delete ON public.discussion_replies;

-- ========== 5) SELECT عام (anon + authenticated) ==========

CREATE POLICY sabora_members_select ON public.members
  FOR SELECT USING (true);
CREATE POLICY sabora_courses_select ON public.courses
  FOR SELECT USING (true);
CREATE POLICY sabora_lessons_select ON public.lessons
  FOR SELECT USING (true);
CREATE POLICY sabora_posts_select ON public.posts
  FOR SELECT USING (true);
CREATE POLICY sabora_discussions_select ON public.discussions
  FOR SELECT USING (true);
CREATE POLICY sabora_replies_select ON public.discussion_replies
  FOR SELECT USING (true);

-- ========== 6) كتابة مملوكة بـ auth.uid() فقط ==========

CREATE POLICY sabora_members_insert ON public.members
  FOR INSERT TO authenticated
  WITH CHECK (auth_user_id = auth.uid());

CREATE POLICY sabora_members_update ON public.members
  FOR UPDATE TO authenticated
  USING (auth_user_id = auth.uid())
  WITH CHECK (auth_user_id = auth.uid());

CREATE POLICY sabora_members_delete ON public.members
  FOR DELETE TO authenticated
  USING (auth_user_id = auth.uid());

CREATE POLICY sabora_posts_insert ON public.posts
  FOR INSERT TO authenticated
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY sabora_posts_update ON public.posts
  FOR UPDATE TO authenticated
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY sabora_posts_delete ON public.posts
  FOR DELETE TO authenticated
  USING (owner_id = auth.uid());

CREATE POLICY sabora_discussions_insert ON public.discussions
  FOR INSERT TO authenticated
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY sabora_discussions_update ON public.discussions
  FOR UPDATE TO authenticated
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY sabora_discussions_delete ON public.discussions
  FOR DELETE TO authenticated
  USING (owner_id = auth.uid());

CREATE POLICY sabora_replies_insert ON public.discussion_replies
  FOR INSERT TO authenticated
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY sabora_replies_update ON public.discussion_replies
  FOR UPDATE TO authenticated
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY sabora_replies_delete ON public.discussion_replies
  FOR DELETE TO authenticated
  USING (owner_id = auth.uid());

-- الكتالوج (courses / lessons) للقراءة فقط من العميل — البذر عبر SQL Editor / service role

-- ========== 7) Realtime ==========

DO $$
BEGIN
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.posts;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.discussions;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.discussion_replies;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
END $$;

-- ========== ملخص ==========
-- الجداول: members, courses, lessons, posts, discussions, discussion_replies
-- FK: lessons→courses, posts/discussions→members, owner/auth_user→auth.users
-- RLS: قراءة عامة | كتابة = auth.uid()
-- Realtime: posts, discussions, discussion_replies
-- sync_state محلي فقط (SQLite) ولم يُضمَّن
