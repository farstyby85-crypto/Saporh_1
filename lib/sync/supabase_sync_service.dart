import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';
import '../services/connectivity_service.dart';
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
class SupabaseSyncService {
  SupabaseSyncService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  bool _initialized = false;

  bool get isConfigured => SupabaseConfig.isConfigured;
  bool get isReady => _initialized && isConfigured;

  Future<bool> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      _initialized = false;
      return false;
    }
    if (_initialized) return true;

    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
    _initialized = true;
    return true;
  }

  SupabaseClient get _client => Supabase.instance.client;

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
            'لم يتم إعداد Supabase. أضف SUPABASE_URL و SUPABASE_ANON_KEY في ملف .env',
      );
    }

    try {
      final pushed = await _pushAll();
      final pulled = await _pullAll();
      await _setLastSync(DateTime.now().toIso8601String());

      return SyncResult(
        success: true,
        message: 'تمت المزامنة مع PostgreSQL/Supabase',
        pushed: pushed,
        pulled: pulled,
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Supabase sync failed: $error\n$stack');
      }
      final offlineLooking = error.toString().toLowerCase().contains('socket') ||
          error.toString().toLowerCase().contains('network') ||
          error.toString().toLowerCase().contains('failed host lookup') ||
          error.toString().toLowerCase().contains('connection');
      return SyncResult(
        success: false,
        message: offlineLooking
            ? ConnectivityService.offlineMessage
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

  Future<int> _pushAll() async {
    var count = 0;
    count += await _upsertTable(
      'members',
      await _database.db.query('members'),
      _mapMember,
    );
    count += await _upsertTable(
      'courses',
      await _database.db.query('courses'),
      _mapCourse,
    );
    count += await _upsertTable(
      'lessons',
      await _database.db.query('lessons'),
      _mapLesson,
    );
    count += await _upsertTable(
      'posts',
      await _database.db.query('posts'),
      _mapPost,
    );
    count += await _upsertTable(
      'discussions',
      await _database.db.query('discussions'),
      _mapDiscussion,
    );
    count += await _upsertTable(
      'discussion_replies',
      await _database.db.query('discussion_replies'),
      _mapReply,
    );
    return count;
  }

  Future<int> _pullAll() async {
    var count = 0;
    count += await _pullTable('members', _writeMember);
    count += await _pullTable('courses', _writeCourse);
    count += await _pullTable('lessons', _writeLesson);
    count += await _pullTable('posts', _writePost);
    count += await _pullTable('discussions', _writeDiscussion);
    count += await _pullTable('discussion_replies', _writeReply);
    return count;
  }

  Future<int> _upsertTable(
    String table,
    List<Map<String, Object?>> rows,
    Map<String, dynamic> Function(Map<String, Object?>) mapper,
  ) async {
    if (rows.isEmpty) return 0;
    final payload = rows.map(mapper).toList();
    await _client.from(table).upsert(payload);
    return payload.length;
  }

  Future<int> _pullTable(
    String table,
    Future<void> Function(Map<String, dynamic>) writer,
  ) async {
    final rows = await _client.from(table).select();
    for (final row in rows) {
      await writer(Map<String, dynamic>.from(row as Map));
    }
    return rows.length;
  }

  Map<String, dynamic> _mapMember(Map<String, Object?> row) => {
        'id': row['id'],
        'name': row['name'],
        'role': row['role'],
        'avatar_label': row['avatar_label'],
        'points': row['points'],
        'is_current': (row['is_current'] as int? ?? 0) == 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapCourse(Map<String, Object?> row) => {
        'id': row['id'],
        'title': row['title'],
        'subtitle': row['subtitle'],
        'category': row['category'],
        'instructor': row['instructor'],
        'lessons_count': row['lessons_count'],
        'duration_hours': row['duration_hours'],
        'learners': row['learners'],
        'progress': row['progress'],
        'accent': row['accent'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapLesson(Map<String, Object?> row) => {
        'id': row['id'],
        'course_id': row['course_id'],
        'title': row['title'],
        'minutes': row['minutes'],
        'completed': (row['completed'] as int? ?? 0) == 1,
        'sort_order': row['sort_order'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapPost(Map<String, Object?> row) => {
        'id': row['id'],
        'author_id': row['author_id'],
        'content': row['content'],
        'time_ago': row['time_ago'],
        'likes': row['likes'],
        'comments': row['comments'],
        'tag': row['tag'],
        'created_at': row['created_at'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapDiscussion(Map<String, Object?> row) => {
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
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Map<String, dynamic> _mapReply(Map<String, Object?> row) => {
        'id': row['id'],
        'discussion_id': row['discussion_id'],
        'author_name': row['author_name'],
        'author_avatar': row['author_avatar'],
        'body': row['body'],
        'created_at': row['created_at'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Future<void> _writeMember(Map<String, dynamic> row) async {
    await _database.db.insert(
      'members',
      {
        'id': row['id'],
        'name': row['name'],
        'role': row['role'],
        'avatar_label': row['avatar_label'],
        'points': row['points'] ?? 0,
        'is_current': (row['is_current'] == true) ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeCourse(Map<String, dynamic> row) async {
    await _database.db.insert(
      'courses',
      {
        'id': row['id'],
        'title': row['title'],
        'subtitle': row['subtitle'],
        'category': row['category'],
        'instructor': row['instructor'],
        'lessons_count': row['lessons_count'] ?? 0,
        'duration_hours': row['duration_hours'] ?? 0,
        'learners': row['learners'] ?? 0,
        'progress': (row['progress'] as num?)?.toDouble() ?? 0,
        'accent': row['accent'] ?? 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeLesson(Map<String, dynamic> row) async {
    await _database.db.insert(
      'lessons',
      {
        'id': row['id'],
        'course_id': row['course_id'],
        'title': row['title'],
        'minutes': row['minutes'] ?? 0,
        'completed': (row['completed'] == true) ? 1 : 0,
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
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _writeReply(Map<String, dynamic> row) async {
    await _database.db.insert(
      'discussion_replies',
      {
        'id': row['id'],
        'discussion_id': row['discussion_id'],
        'author_name': row['author_name'],
        'author_avatar': row['author_avatar'],
        'body': row['body'],
        'created_at': row['created_at'] ?? 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
