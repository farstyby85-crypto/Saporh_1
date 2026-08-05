import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';
import '../services/connectivity_service.dart';
import 'secure_session_storage.dart';
import 'supabase_config.dart';

class SyncResult {
  const SyncResult({
    required this.success,
    required this.message,
    this.pushed = 0,
    this.pulled = 0,
  });

  final bool success;
  final String message;
  final int pushed;
  final int pulled;
}

/// Bidirectional sync between local SQLite and Supabase (PostgreSQL).
///
/// Write sync and Realtime require an authenticated JWT session so RLS
/// policies using `auth.uid()` succeed. The anon key alone is not enough.
class SupabaseSyncService {
  SupabaseSyncService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  bool _initialized = false;
  RealtimeChannel? _realtimeChannel;
  Timer? _softPullTimer;
  VoidCallback? onRealtimeChange;

  /// Increments when Realtime delivers a change or a soft pull finishes.
  /// UI (e.g. [ShellScreen]) can listen and refresh lists.
  final ValueNotifier<int> realtimeTick = ValueNotifier<int>(0);

  static const authRequiredMessage =
      'سجّل الدخول أولاً لإرسال JWT مع طلبات المزامنة الكتابية والبث المباشر.';

  bool get isConfigured => SupabaseConfig.isConfigured;
  bool get isReady => _initialized && isConfigured;

  bool get hasJwtSession {
    if (!isReady) return false;
    return _client.auth.currentSession != null;
  }

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<bool> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      _initialized = false;
      return false;
    }
    if (_initialized) return true;

    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: createSessionLocalStorage(),
      ),
    );
    _initialized = true;

    // Restore Realtime if a persisted session already exists.
    if (hasJwtSession) {
      await startRealtime();
    }
    return true;
  }

  SupabaseClient get _client => Supabase.instance.client;

  /// Called after sign-in / sign-up: link local profile + open Realtime with JWT.
  Future<void> onAuthenticated() async {
    if (!isReady) return;
    await linkLocalProfileToAuthUser();
    await startRealtime();
  }

  /// Seed demo member ids from [SampleData] (`u0`, `u1`, …). Claiming their
  /// authored rows would let every fresh install race over the same remote ids.
  static final _seedMemberIdPattern = RegExp(r'^u\d+$');

  Future<void> linkLocalProfileToAuthUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final authId = user.id;
    final metaName = user.userMetadata?['full_name'] as String?;
    final emailLocal = user.email?.split('@').first;
    final displayName = (metaName != null && metaName.trim().isNotEmpty)
        ? metaName.trim()
        : (emailLocal != null && emailLocal.isNotEmpty ? emailLocal : 'متعلّم سبوره');
    final avatar =
        displayName.isNotEmpty ? String.fromCharCodes(displayName.runes.take(1)) : 'م';

    final current = await _database.db.query(
      'members',
      where: 'is_current = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (current.isEmpty) {
      await _database.db.insert('members', {
        'id': authId,
        'name': displayName,
        'role': 'متعلّم',
        'avatar_label': avatar,
        'points': 0,
        'is_current': 1,
        'auth_user_id': authId,
      });
      return;
    }

    final localId = current.first['id']! as String;
    final isSeedProfile =
        _seedMemberIdPattern.hasMatch(localId) && localId != authId;

    if (isSeedProfile) {
      // Detach the shared demo profile and bind a per-auth member row instead.
      await _database.db.update(
        'members',
        {'is_current': 0},
        where: 'id = ?',
        whereArgs: [localId],
      );

      final existingAuth = await _database.db.query(
        'members',
        where: 'id = ? OR auth_user_id = ?',
        whereArgs: [authId, authId],
        limit: 1,
      );

      if (existingAuth.isEmpty) {
        await _database.db.insert('members', {
          'id': authId,
          'name': displayName,
          'role': 'متعلّم',
          'avatar_label': avatar,
          'points': 0,
          'is_current': 1,
          'auth_user_id': authId,
        });
      } else {
        final boundId = existingAuth.first['id']! as String;
        await _database.db.rawUpdate(
          'UPDATE members SET is_current = 0 WHERE id != ?',
          [boundId],
        );
        await _database.db.update(
          'members',
          {
            'is_current': 1,
            'auth_user_id': authId,
            if (metaName != null && metaName.trim().isNotEmpty)
              'name': displayName,
          },
          where: 'id = ?',
          whereArgs: [boundId],
        );
      }
      // Never claim seed-authored demo posts/discussions (`author_id` u0…).
      return;
    }

    await _database.db.update(
      'members',
      {
        'auth_user_id': authId,
        if (metaName != null && metaName.trim().isNotEmpty) 'name': displayName,
      },
      where: 'id = ?',
      whereArgs: [localId],
    );

    // Claim only content authored by this non-seed local member.
    await _database.db.update(
      'posts',
      {'owner_id': authId},
      where: 'author_id = ? AND (owner_id IS NULL OR owner_id = ?)',
      whereArgs: [localId, authId],
    );
    await _database.db.update(
      'discussions',
      {'owner_id': authId},
      where: 'author_id = ? AND (owner_id IS NULL OR owner_id = ?)',
      whereArgs: [localId, authId],
    );
    // Replies set owner_id at insert time when authenticated.
  }

  /// Opens a Realtime websocket; Supabase attaches the current JWT automatically.
  Future<void> startRealtime() async {
    if (!isReady || !hasJwtSession) return;

    await stopRealtime();

    final channel = _client.channel('sabora-community');
    void notify() {
      onRealtimeChange?.call();
      _scheduleSoftPull();
    }

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'posts',
          callback: (_) => notify(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'discussions',
          callback: (_) => notify(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'discussion_replies',
          callback: (_) => notify(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'post_likes',
          callback: (_) => notify(),
        )
        .subscribe();

    _realtimeChannel = channel;
    if (kDebugMode) {
      debugPrint('Realtime subscribed with JWT session');
    }
  }

  void _scheduleSoftPull() {
    _softPullTimer?.cancel();
    _softPullTimer = Timer(const Duration(milliseconds: 900), () async {
      try {
        // Realtime only watches community tables — avoid clobbering local
        // course/lesson progress with a full catalog pull.
        await _pullCommunityContent();
        realtimeTick.value = realtimeTick.value + 1;
        onRealtimeChange?.call();
      } catch (error, stack) {
        if (kDebugMode) {
          debugPrint('Realtime soft pull failed: $error\n$stack');
        }
      }
    });
  }

  Future<void> stopRealtime() async {
    _softPullTimer?.cancel();
    _softPullTimer = null;
    final channel = _realtimeChannel;
    if (channel == null) return;
    await _client.removeChannel(channel);
    _realtimeChannel = null;
  }

  Future<SyncResult> syncNow({bool Function()? isOnline}) async {
    final online = isOnline?.call() ?? true;
    if (!online) {
      return const SyncResult(
        success: false,
        message: ConnectivityService.offlineMessage,
      );
    }

    if (!await initialize()) {
      return const SyncResult(
        success: false,
        message:
            'لم يتم إعداد Supabase. أضف SUPABASE_URL و SUPABASE_ANON_KEY في ملف .env.local',
      );
    }

    // Pulls can work as anon (public SELECT). Writes + realtime need JWT.
    if (!hasJwtSession) {
      try {
        final pulled = await _pullCatalogAndPublicContent();
        await _setLastSync(DateTime.now().toUtc().toIso8601String());
        return SyncResult(
          success: true,
          message:
              'تم سحب المحتوى العام. للكتابة و Realtime: $authRequiredMessage',
          pulled: pulled,
        );
      } catch (error, stack) {
        if (kDebugMode) {
          debugPrint('Anon pull failed: $error\n$stack');
        }
        final text = error.toString().toLowerCase();
        final offlineLooking = text.contains('socket') ||
            text.contains('network') ||
            text.contains('failed host lookup') ||
            text.contains('connection');
        return SyncResult(
          success: false,
          message: offlineLooking
              ? ConnectivityService.offlineMessage
              : 'فشل سحب المحتوى. تحقق من الاتصال وإعدادات Supabase ثم أعد المحاولة.',
        );
      }
    }

    try {
      await linkLocalProfileToAuthUser();
      final pushed = await _pushOwnedContent();
      final pulled = await _pullAll();
      await startRealtime();
      await _setLastSync(DateTime.now().toUtc().toIso8601String());

      return SyncResult(
        success: true,
        message: 'تمت المزامنة مع JWT (auth.uid) + PostgreSQL/Supabase',
        pushed: pushed,
        pulled: pulled,
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Supabase sync failed: $error\n$stack');
      }
      final text = error.toString().toLowerCase();
      final offlineLooking = text.contains('socket') ||
          text.contains('network') ||
          text.contains('failed host lookup') ||
          text.contains('connection');
      final rlsLooking = text.contains('row-level security') ||
          text.contains('42501') ||
          text.contains('permission denied') ||
          text.contains('jwt');
      return SyncResult(
        success: false,
        message: offlineLooking
            ? ConnectivityService.offlineMessage
            : rlsLooking
                ? 'رفضت سياسات RLS الكتابة. تأكد من تسجيل الدخول وتشغيل setup_all.sql (يشمل 003/004)'
                : 'فشلت المزامنة. تحقق من الاتصال وحاول مرة أخرى.',
      );
    }
  }

  Future<String?> lastSyncAt() async {
    final rows = await _database.db.query(
      'sync_state',
      where: 'key = ?',
      whereArgs: ['last_sync_at'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> _setLastSync(String value) async {
    await _database.db.insert(
      'sync_state',
      {'key': 'last_sync_at', 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> _pushOwnedContent() async {
    final uid = currentUserId;
    if (uid == null) return 0;

    await _captureLocalProgressForUser(uid);

    var count = 0;

    final members = await _database.db.query(
      'members',
      where: 'auth_user_id = ? OR is_current = ?',
      whereArgs: [uid, 1],
    );
    count += await _upsertTable(
      'members',
      members.map((row) => _mapMember(row, uid)).toList(),
    );

    final posts = await _database.db.query(
      'posts',
      where: 'owner_id = ?',
      whereArgs: [uid],
    );
    count += await _upsertTable(
      'posts',
      posts.map((row) => _mapPost(row, uid)).toList(),
    );

    final discussions = await _database.db.query(
      'discussions',
      where: 'owner_id = ?',
      whereArgs: [uid],
    );
    count += await _upsertTable(
      'discussions',
      discussions.map((row) => _mapDiscussion(row, uid)).toList(),
    );

    final replies = await _database.db.query(
      'discussion_replies',
      where: 'owner_id = ?',
      whereArgs: [uid],
    );
    count += await _upsertTable(
      'discussion_replies',
      replies.map((row) => _mapReply(row, uid)).toList(),
    );

    final courseProgress = await _database.db.query(
      'user_course_progress',
      where: 'owner_id = ?',
      whereArgs: [uid],
    );
    count += await _upsertTable(
      'user_course_progress',
      courseProgress.map(_mapCourseProgress).toList(),
    );

    final lessonProgress = await _database.db.query(
      'user_lesson_progress',
      where: 'owner_id = ?',
      whereArgs: [uid],
    );
    count += await _upsertTable(
      'user_lesson_progress',
      lessonProgress.map(_mapLessonProgress).toList(),
    );

    final likes = await _database.db.query(
      'post_likes',
      where: 'owner_id = ?',
      whereArgs: [uid],
    );
    count += await _upsertTable(
      'post_likes',
      likes.map(_mapPostLike).toList(),
    );

    return count;
  }

  /// Copies denormalized local catalog progress into owned sync tables.
  Future<void> _captureLocalProgressForUser(String uid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final courses = await _database.db.query(
      'courses',
      columns: ['id', 'progress'],
      where: 'progress > ?',
      whereArgs: [0],
    );
    for (final course in courses) {
      final courseId = course['id'] as String?;
      if (courseId == null) continue;
      final progress = (course['progress'] as num?)?.toDouble() ?? 0;
      final existing = await _database.db.query(
        'user_course_progress',
        columns: ['progress'],
        where: 'owner_id = ? AND course_id = ?',
        whereArgs: [uid, courseId],
        limit: 1,
      );
      final localOwned = existing.isEmpty
          ? 0.0
          : (existing.first['progress'] as num?)?.toDouble() ?? 0.0;
      final merged = progress >= localOwned ? progress : localOwned;
      await _database.db.insert(
        'user_course_progress',
        {
          'id': '${uid}_$courseId',
          'owner_id': uid,
          'course_id': courseId,
          'progress': merged,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    final lessons = await _database.db.query(
      'lessons',
      columns: ['id', 'course_id', 'completed'],
      where: 'completed = ?',
      whereArgs: [1],
    );
    for (final lesson in lessons) {
      final lessonId = lesson['id'] as String?;
      final courseId = lesson['course_id'] as String?;
      if (lessonId == null || courseId == null) continue;
      await _database.db.insert(
        'user_lesson_progress',
        {
          'id': '${uid}_$lessonId',
          'owner_id': uid,
          'lesson_id': lessonId,
          'course_id': courseId,
          'completed': 1,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<int> _pullCatalogAndPublicContent() async {
    var count = 0;
    count += await _pullTable('courses', _writeCourse);
    count += await _pullTable('lessons', _writeLesson);
    count += await _pullOwnedProgress();
    count += await _pullCommunityContent();
    return count;
  }

  Future<int> _pullCommunityContent() async {
    var count = 0;
    count += await _pullTable('members', _writeMember);
    count += await _pullTable('posts', _writePost);
    count += await _pullTable('discussions', _writeDiscussion);
    count += await _pullTable('discussion_replies', _writeReply);
    count += await _pullTable('post_likes', _writePostLike);
    return count;
  }

  Future<int> _pullOwnedProgress() async {
    if (!hasJwtSession) return 0;
    var count = 0;
    count += await _pullTable('user_course_progress', _writeCourseProgress);
    count += await _pullTable('user_lesson_progress', _writeLessonProgress);
    return count;
  }

  Future<int> _pullAll() => _pullCatalogAndPublicContent();

  Future<int> _upsertTable(
    String table,
    List<Map<String, dynamic>> payload,
  ) async {
    if (payload.isEmpty) return 0;
    await _client.from(table).upsert(payload);
    return payload.length;
  }

  static const _pullPageSize = 200;

  /// Tables that support incremental pull via `updated_at`.
  static const _incrementalUpdatedAtTables = <String>{
    'members',
    'courses',
    'lessons',
    'posts',
    'discussions',
    'discussion_replies',
    'user_course_progress',
    'user_lesson_progress',
  };

  Future<int> _pullTable(
    String table,
    Future<void> Function(Map<String, dynamic>) writer, {
    bool incremental = true,
  }) async {
    var total = 0;
    var from = 0;
    final sinceRaw = incremental ? await lastSyncAt() : null;
    final since = (sinceRaw != null && sinceRaw.isNotEmpty) ? sinceRaw : null;
    final useUpdatedAt =
        since != null && _incrementalUpdatedAtTables.contains(table);
    // post_likes has created_at (epoch ms) instead of updated_at.
    final useCreatedAt = since != null && table == 'post_likes';
    final sinceEpochMs = useCreatedAt
        ? DateTime.tryParse(since)?.toUtc().millisecondsSinceEpoch
        : null;

    while (true) {
      final to = from + _pullPageSize - 1;
      var query = _client.from(table).select();
      if (useUpdatedAt) {
        query = query.gt('updated_at', since);
      } else if (useCreatedAt && sinceEpochMs != null) {
        query = query.gt('created_at', sinceEpochMs);
      }
      final rows = await query.range(from, to);
      if (rows.isEmpty) break;
      // Apply a page inside one SQLite transaction to cut per-row commit cost.
      await _database.db.transaction((_) async {
        for (final row in rows) {
          await writer(Map<String, dynamic>.from(row));
        }
      });
      total += rows.length;
      if (rows.length < _pullPageSize) break;
      from += _pullPageSize;
    }
    return total;
  }

  Map<String, dynamic> _mapMember(Map<String, Object?> row, String uid) => {
        'id': row['id'],
        'name': row['name'],
        'role': row['role'],
        'avatar_label': row['avatar_label'],
        'points': row['points'],
        'is_current': (row['is_current'] as int? ?? 0) == 1,
        'auth_user_id': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapPost(Map<String, Object?> row, String uid) => {
        'id': row['id'],
        'author_id': row['author_id'],
        'content': row['content'],
        'time_ago': row['time_ago'],
        // likes are maintained via post_likes + DB trigger — do not clobber.
        'comments': row['comments'],
        'tag': row['tag'],
        'created_at': row['created_at'],
        'owner_id': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapDiscussion(Map<String, Object?> row, String uid) => {
        'id': row['id'],
        'title': row['title'],
        'body': row['body'],
        'author_id': row['author_id'],
        'replies': row['replies'],
        'views': row['views'],
        'category': row['category'],
        'time_ago': row['time_ago'],
        'answered': (row['answered'] as int? ?? 0) == 1,
        'created_at': row['created_at'],
        'owner_id': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapReply(Map<String, Object?> row, String uid) => {
        'id': row['id'],
        'discussion_id': row['discussion_id'],
        'author_name': row['author_name'],
        'author_avatar': row['author_avatar'],
        'body': row['body'],
        'created_at': row['created_at'],
        'owner_id': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapCourseProgress(Map<String, Object?> row) => {
        'id': row['id'],
        'owner_id': row['owner_id'],
        'course_id': row['course_id'],
        'progress': row['progress'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapLessonProgress(Map<String, Object?> row) => {
        'id': row['id'],
        'owner_id': row['owner_id'],
        'lesson_id': row['lesson_id'],
        'course_id': row['course_id'],
        'completed': (row['completed'] as int? ?? 0) == 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapPostLike(Map<String, Object?> row) => {
        'id': row['id'],
        'owner_id': row['owner_id'],
        'post_id': row['post_id'],
        'created_at': row['created_at'] ?? 0,
      };

  Future<void> _writeMember(Map<String, dynamic> row) async {
    final id = row['id'] as String;
    final existing = await _database.db.query(
      'members',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final localWasCurrent =
        existing.isNotEmpty && (existing.first['is_current'] as int? ?? 0) == 1;
    final authId = currentUserId;
    final rowAuth = row['auth_user_id']?.toString();
    final matchesAuth = authId != null && rowAuth != null && rowAuth == authId;
    // Never let a remote demo row steal the local "current user" flag.
    final isCurrent = localWasCurrent || matchesAuth;

    await _database.db.insert(
      'members',
      {
        'id': id,
        'name': row['name'],
        'role': row['role'],
        'avatar_label': row['avatar_label'],
        'points': row['points'] ?? 0,
        'is_current': isCurrent ? 1 : 0,
        'auth_user_id': row['auth_user_id'] ??
            (existing.isNotEmpty ? existing.first['auth_user_id'] : null),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (isCurrent) {
      await _database.db.update(
        'members',
        {'is_current': 0},
        where: 'id != ?',
        whereArgs: [id],
      );
    }
  }

  Future<void> _writeCourse(Map<String, dynamic> row) async {
    final id = row['id'] as String;
    final existing = await _database.db.query(
      'courses',
      columns: ['progress'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final localProgress = existing.isEmpty
        ? 0.0
        : (existing.first['progress'] as num?)?.toDouble() ?? 0.0;
    final remoteProgress = (row['progress'] as num?)?.toDouble() ?? 0.0;
    // Preserve the user's local learning progress; catalog rows are shared.
    final progress =
        localProgress >= remoteProgress ? localProgress : remoteProgress;

    await _database.db.insert(
      'courses',
      {
        'id': id,
        'title': row['title'],
        'subtitle': row['subtitle'],
        'category': row['category'],
        'instructor': row['instructor'],
        'lessons_count': row['lessons_count'] ?? 0,
        'duration_hours': row['duration_hours'] ?? 0,
        'learners': row['learners'] ?? 0,
        'progress': progress,
        'accent': row['accent'] ?? 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeLesson(Map<String, dynamic> row) async {
    final id = row['id'] as String;
    final existing = await _database.db.query(
      'lessons',
      columns: ['completed'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final localCompleted =
        existing.isNotEmpty && (existing.first['completed'] as int? ?? 0) == 1;
    final remoteCompleted = row['completed'] == true;
    final completed = localCompleted || remoteCompleted;

    await _database.db.insert(
      'lessons',
      {
        'id': id,
        'course_id': row['course_id'],
        'title': row['title'],
        'minutes': row['minutes'] ?? 0,
        'completed': completed ? 1 : 0,
        'sort_order': row['sort_order'] ?? 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writePost(Map<String, dynamic> row) async {
    await _database.db.insert(
      'posts',
      {
        'id': row['id'],
        'author_id': row['author_id'],
        'content': row['content'],
        'time_ago': row['time_ago'] ?? '',
        'likes': row['likes'] ?? 0,
        'comments': row['comments'] ?? 0,
        'tag': row['tag'] ?? '',
        'created_at': row['created_at'] ?? 0,
        'owner_id': row['owner_id'],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeDiscussion(Map<String, dynamic> row) async {
    await _database.db.insert(
      'discussions',
      {
        'id': row['id'],
        'title': row['title'],
        'body': row['body'],
        'author_id': row['author_id'],
        'replies': row['replies'] ?? 0,
        'views': row['views'] ?? 0,
        'category': row['category'] ?? '',
        'time_ago': row['time_ago'] ?? '',
        'answered': (row['answered'] == true) ? 1 : 0,
        'created_at': row['created_at'] ?? 0,
        'owner_id': row['owner_id'],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeReply(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    final discussionId = row['discussion_id']?.toString();
    if (id == null || discussionId == null) return;
    await _database.db.insert(
      'discussion_replies',
      {
        'id': id,
        'discussion_id': discussionId,
        'author_name': row['author_name'] ?? '',
        'author_avatar': row['author_avatar'] ?? '',
        'body': row['body'] ?? '',
        'created_at': row['created_at'] ?? 0,
        'owner_id': row['owner_id']?.toString(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeCourseProgress(Map<String, dynamic> row) async {
    final ownerId = row['owner_id']?.toString();
    final courseId = row['course_id']?.toString();
    final id = row['id']?.toString() ??
        (ownerId != null && courseId != null ? '${ownerId}_$courseId' : null);
    if (ownerId == null || courseId == null || id == null) return;

    final remoteProgress = (row['progress'] as num?)?.toDouble() ?? 0;
    final updatedAt = row['updated_at'] is int
        ? row['updated_at'] as int
        : DateTime.tryParse(row['updated_at']?.toString() ?? '')
                ?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch;

    await _database.db.insert(
      'user_course_progress',
      {
        'id': id,
        'owner_id': ownerId,
        'course_id': courseId,
        'progress': remoteProgress,
        'updated_at': updatedAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Apply owned progress onto local catalog row for the signed-in user only.
    if (ownerId == currentUserId) {
      final existing = await _database.db.query(
        'courses',
        columns: ['progress'],
        where: 'id = ?',
        whereArgs: [courseId],
        limit: 1,
      );
      if (existing.isEmpty) return;
      final local = (existing.first['progress'] as num?)?.toDouble() ?? 0;
      final merged = remoteProgress >= local ? remoteProgress : local;
      await _database.db.update(
        'courses',
        {'progress': merged},
        where: 'id = ?',
        whereArgs: [courseId],
      );
    }
  }

  Future<void> _writeLessonProgress(Map<String, dynamic> row) async {
    final ownerId = row['owner_id']?.toString();
    final lessonId = row['lesson_id']?.toString();
    final courseId = row['course_id']?.toString();
    final id = row['id']?.toString() ??
        (ownerId != null && lessonId != null ? '${ownerId}_$lessonId' : null);
    if (ownerId == null || lessonId == null || courseId == null || id == null) {
      return;
    }

    final completed = row['completed'] == true || row['completed'] == 1;
    final updatedAt = row['updated_at'] is int
        ? row['updated_at'] as int
        : DateTime.tryParse(row['updated_at']?.toString() ?? '')
                ?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch;

    await _database.db.insert(
      'user_lesson_progress',
      {
        'id': id,
        'owner_id': ownerId,
        'lesson_id': lessonId,
        'course_id': courseId,
        'completed': completed ? 1 : 0,
        'updated_at': updatedAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (ownerId == currentUserId && completed) {
      await _database.db.update(
        'lessons',
        {'completed': 1},
        where: 'id = ?',
        whereArgs: [lessonId],
      );
    }
  }

  Future<void> _writePostLike(Map<String, dynamic> row) async {
    final ownerId = row['owner_id']?.toString();
    final postId = row['post_id']?.toString();
    final id = row['id']?.toString() ??
        (ownerId != null && postId != null ? '${ownerId}_$postId' : null);
    if (ownerId == null || postId == null || id == null) return;

    await _database.db.insert(
      'post_likes',
      {
        'id': id,
        'owner_id': ownerId,
        'post_id': postId,
        'created_at': row['created_at'] ?? 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
