import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../data/sample_data.dart';

/// Local relational database for the Sabora educational community app.
///
/// Uses SQLite — appropriate for structured courses, lessons, discussions,
/// and offline-first community content.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Database get db {
    final database = _db;
    if (database == null) {
      throw StateError('AppDatabase.init() must be called before use.');
    }
    return database;
  }

  bool get isReady => _db != null;

  Future<void> init({bool inMemory = false}) async {
    if (_db != null) return;

    await _configureFactory();

    // Web WASM/worker SQLite is flaky behind simple static servers; prefer
    // in-memory for browser previews unless a path is forced.
    final useMemory = inMemory || kIsWeb;
    final path = useMemory ? inMemoryDatabasePath : await _resolvePath();
    _db = await openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );

    await _seedIfEmpty();
  }

  Future<void> _configureFactory() async {
    if (kIsWeb) {
      // Basic worker avoids SharedArrayBuffer / COOP+COEP requirements that
      // break simple static hosts (GitHub Pages, python http.server, etc.).
      databaseFactory = databaseFactoryFfiWebBasicWebWorker;
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<String> _resolvePath() async {
    if (kIsWeb) {
      return 'sabora_community.db';
    }

    if (defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      final dir = await getApplicationDocumentsDirectory();
      return p.join(dir.path, 'sabora_community.db');
    }

    return p.join(await getDatabasesPath(), 'sabora_community.db');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE members (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        avatar_label TEXT NOT NULL,
        points INTEGER NOT NULL DEFAULT 0,
        is_current INTEGER NOT NULL DEFAULT 0,
        auth_user_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE courses (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        category TEXT NOT NULL,
        instructor TEXT NOT NULL,
        lessons_count INTEGER NOT NULL,
        duration_hours INTEGER NOT NULL,
        learners INTEGER NOT NULL,
        progress REAL NOT NULL DEFAULT 0,
        accent INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE lessons (
        id TEXT PRIMARY KEY NOT NULL,
        course_id TEXT NOT NULL,
        title TEXT NOT NULL,
        minutes INTEGER NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE posts (
        id TEXT PRIMARY KEY NOT NULL,
        author_id TEXT NOT NULL,
        content TEXT NOT NULL,
        time_ago TEXT NOT NULL,
        likes INTEGER NOT NULL DEFAULT 0,
        comments INTEGER NOT NULL DEFAULT 0,
        tag TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        owner_id TEXT,
        FOREIGN KEY (author_id) REFERENCES members(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE discussions (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        author_id TEXT NOT NULL,
        replies INTEGER NOT NULL DEFAULT 0,
        views INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL,
        time_ago TEXT NOT NULL,
        answered INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        owner_id TEXT,
        FOREIGN KEY (author_id) REFERENCES members(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE discussion_replies (
        id TEXT PRIMARY KEY NOT NULL,
        discussion_id TEXT NOT NULL,
        author_name TEXT NOT NULL,
        author_avatar TEXT NOT NULL,
        body TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        owner_id TEXT,
        FOREIGN KEY (discussion_id) REFERENCES discussions(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_courses_category ON courses(category)',
    );
    await db.execute(
      'CREATE INDEX idx_discussions_category ON discussions(category)',
    );
    await db.execute(
      'CREATE INDEX idx_posts_created ON posts(created_at DESC)',
    );

    await db.execute('''
      CREATE TABLE sync_state (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL
      )
    ''');

    await _createProgressAndLikesTables(db);
  }

  Future<void> _createProgressAndLikesTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_course_progress (
        id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL,
        course_id TEXT NOT NULL,
        progress REAL NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        UNIQUE(owner_id, course_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_lesson_progress (
        id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL,
        lesson_id TEXT NOT NULL,
        course_id TEXT NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        UNIQUE(owner_id, lesson_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS post_likes (
        id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL,
        post_id TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(owner_id, post_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ucp_owner ON user_course_progress(owner_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ulp_owner ON user_lesson_progress(owner_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_post_likes_post ON post_likes(post_id)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_state (
          key TEXT PRIMARY KEY NOT NULL,
          value TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE members ADD COLUMN auth_user_id TEXT');
      await db.execute('ALTER TABLE posts ADD COLUMN owner_id TEXT');
      await db.execute('ALTER TABLE discussions ADD COLUMN owner_id TEXT');
      await db.execute(
        'ALTER TABLE discussion_replies ADD COLUMN owner_id TEXT',
      );
    }
    if (oldVersion < 4) {
      await _createProgressAndLikesTables(db);
    }
  }

  Future<void> _seedIfEmpty() async {
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) AS c FROM members'),
        ) ??
        0;
    if (count > 0) return;

    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;

    void insertMember(dynamic member, {bool current = false}) {
      batch.insert('members', {
        'id': member.id,
        'name': member.name,
        'role': member.role,
        'avatar_label': member.avatarLabel,
        'points': member.points,
        'is_current': current ? 1 : 0,
      });
    }

    insertMember(SampleData.currentUser, current: true);
    for (final member in SampleData.members) {
      insertMember(member);
    }

    for (final course in SampleData.courses) {
      batch.insert('courses', {
        'id': course.id,
        'title': course.title,
        'subtitle': course.subtitle,
        'category': course.category,
        'instructor': course.instructor,
        'lessons_count': course.lessons,
        'duration_hours': course.durationHours,
        'learners': course.learners,
        'progress': course.progress,
        'accent': course.accent,
      });
    }

    for (var i = 0; i < SampleData.lessons.length; i++) {
      final lesson = SampleData.lessons[i];
      batch.insert('lessons', {
        'id': lesson.id,
        'course_id': 'c1',
        'title': lesson.title,
        'minutes': lesson.minutes,
        'completed': lesson.completed ? 1 : 0,
        'sort_order': i,
      });
    }

    for (var i = 0; i < SampleData.posts.length; i++) {
      final post = SampleData.posts[i];
      batch.insert('posts', {
        'id': post.id,
        'author_id': post.author.id,
        'content': post.content,
        'time_ago': post.timeAgo,
        'likes': post.likes,
        'comments': post.comments,
        'tag': post.tag,
        'created_at': now - (i * 3600000),
      });
    }

    for (var i = 0; i < SampleData.discussions.length; i++) {
      final topic = SampleData.discussions[i];
      batch.insert('discussions', {
        'id': topic.id,
        'title': topic.title,
        'body': topic.body,
        'author_id': topic.author.id,
        'replies': topic.replies,
        'views': topic.views,
        'category': topic.category,
        'time_ago': topic.timeAgo,
        'answered': topic.answered ? 1 : 0,
        'created_at': now - (i * 7200000),
      });
    }

    const defaultReplies = [
      (
        'r1',
        'd1',
        'نورة السبيعي',
        'ن',
        'جرّب تقنية بومودورو: ٢٥ دقيقة تركيز ثم ٥ راحة، وخصّص يوماً واحداً للمراجعة الشاملة.'
      ),
      (
        'r2',
        'd1',
        'أحمد القحطاني',
        'أ',
        'أنصح بتثبيت هدف أسبوعي واحد لكل دورة بدل متابعة الكل يومياً. هذا يقلل التشتت كثيراً.'
      ),
      (
        'r3',
        'd1',
        'سارة الحربي',
        'س',
        'يمكن أيضاً مشاركة جدولك هنا ليحصل على ملاحظات من المجتمع.'
      ),
    ];

    for (final reply in defaultReplies) {
      batch.insert('discussion_replies', {
        'id': reply.$1,
        'discussion_id': reply.$2,
        'author_name': reply.$3,
        'author_avatar': reply.$4,
        'body': reply.$5,
        'created_at': now,
      });
    }

    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
