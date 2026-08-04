import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../database/app_database.dart';
import '../data/sample_data.dart';
import '../models/models.dart';

class DiscussionReply {
  const DiscussionReply({
    required this.id,
    required this.discussionId,
    required this.authorName,
    required this.authorAvatar,
    required this.body,
  });

  final String id;
  final String discussionId;
  final String authorName;
  final String authorAvatar;
  final String body;
}

/// Data access layer over the Sabora SQLite database.
class CommunityRepository {
  CommunityRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<CommunityMember> getCurrentUser() async {
    final rows = await _database.db.query(
      'members',
      where: 'is_current = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return SampleData.currentUser;
    return _memberFromMap(rows.first) ?? SampleData.currentUser;
  }

  Future<List<Course>> getCourses({
    String category = 'الكل',
    int limit = 100,
  }) async {
    final rows = category == 'الكل'
        ? await _database.db.query(
            'courses',
            orderBy: 'title COLLATE NOCASE',
            limit: limit,
          )
        : await _database.db.query(
            'courses',
            where: 'category = ?',
            whereArgs: [category],
            orderBy: 'title COLLATE NOCASE',
            limit: limit,
          );
    return rows.map(_courseFromMap).whereType<Course>().toList();
  }

  Future<Course?> getCourse(String id) async {
    final rows = await _database.db.query(
      'courses',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _courseFromMap(rows.first);
  }

  Future<List<Course>> getEnrolledCourses({int limit = 50}) async {
    final rows = await _database.db.query(
      'courses',
      where: 'progress > ?',
      whereArgs: [0],
      orderBy: 'progress DESC',
      limit: limit,
    );
    return rows.map(_courseFromMap).whereType<Course>().toList();
  }

  Future<List<Lesson>> getLessonsForCourse(
    String courseId, {
    int limit = 100,
  }) async {
    final rows = await _database.db.query(
      'lessons',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'sort_order ASC',
      limit: limit,
    );
    if (rows.isEmpty && courseId != 'c1') {
      // Shared starter curriculum until per-course content is authored.
      return getLessonsForCourse('c1', limit: limit);
    }
    return rows.map(_lessonFromMap).whereType<Lesson>().toList();
  }

  Future<void> updateCourseProgress(
    String courseId,
    double progress, {
    String? ownerId,
  }) async {
    final clamped = progress.clamp(0.0, 1.0);
    await _database.db.update(
      'courses',
      {'progress': clamped},
      where: 'id = ?',
      whereArgs: [courseId],
    );
    if (ownerId == null || ownerId.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _database.db.insert(
      'user_course_progress',
      {
        'id': '${ownerId}_$courseId',
        'owner_id': ownerId,
        'course_id': courseId,
        'progress': clamped,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> toggleLessonCompleted(
    String lessonId,
    bool completed, {
    String? ownerId,
    String? courseId,
  }) async {
    await _database.db.update(
      'lessons',
      {'completed': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [lessonId],
    );
    if (ownerId == null || ownerId.isEmpty) return;

    var resolvedCourseId = courseId;
    if (resolvedCourseId == null || resolvedCourseId.isEmpty) {
      final rows = await _database.db.query(
        'lessons',
        columns: ['course_id'],
        where: 'id = ?',
        whereArgs: [lessonId],
        limit: 1,
      );
      resolvedCourseId = rows.isEmpty ? null : rows.first['course_id'] as String?;
    }
    if (resolvedCourseId == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    await _database.db.insert(
      'user_lesson_progress',
      {
        'id': '${ownerId}_$lessonId',
        'owner_id': ownerId,
        'lesson_id': lessonId,
        'course_id': resolvedCourseId,
        'completed': completed ? 1 : 0,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<FeedPost>> getFeedPosts({int limit = 50}) async {
    final rows = await _database.db.rawQuery('''
      SELECT
        p.id AS post_id,
        p.content,
        p.time_ago,
        p.likes,
        p.comments,
        p.tag,
        m.id AS author_id,
        m.name AS author_name,
        m.role AS author_role,
        m.avatar_label AS author_avatar,
        m.points AS author_points
      FROM posts p
      INNER JOIN members m ON m.id = p.author_id
      ORDER BY p.created_at DESC
      LIMIT ?
    ''', [limit]);

    return rows.map(_feedPostFromMap).whereType<FeedPost>().toList();
  }

  /// Returns true when a new like was recorded (false if already liked).
  Future<bool> likePost(String postId, {String? ownerId}) async {
    if (ownerId != null && ownerId.isNotEmpty) {
      final existing = await _database.db.query(
        'post_likes',
        columns: ['id'],
        where: 'owner_id = ? AND post_id = ?',
        whereArgs: [ownerId, postId],
        limit: 1,
      );
      if (existing.isNotEmpty) return false;
      await _database.db.insert(
        'post_likes',
        {
          'id': '${ownerId}_$postId',
          'owner_id': ownerId,
          'post_id': postId,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await _database.db.rawUpdate(
      'UPDATE posts SET likes = likes + 1 WHERE id = ?',
      [postId],
    );
    return true;
  }

  Future<List<DiscussionTopic>> getDiscussions({
    String category = 'الكل',
    int limit = 50,
  }) async {
    final filter = category == 'الكل' ? '' : 'WHERE d.category = ?';
    final args =
        category == 'الكل' ? <Object>[limit] : <Object>[category, limit];

    final rows = await _database.db.rawQuery(
      '''
      SELECT
        d.id AS discussion_id,
        d.title,
        d.body,
        d.replies,
        d.views,
        d.category,
        d.time_ago,
        d.answered,
        m.id AS author_id,
        m.name AS author_name,
        m.role AS author_role,
        m.avatar_label AS author_avatar,
        m.points AS author_points
      FROM discussions d
      INNER JOIN members m ON m.id = d.author_id
      $filter
      ORDER BY d.created_at DESC
      LIMIT ?
      ''',
      args,
    );

    return rows.map(_discussionFromMap).whereType<DiscussionTopic>().toList();
  }

  Future<DiscussionTopic?> getDiscussion(String id) async {
    final rows = await _database.db.rawQuery(
      '''
      SELECT
        d.id AS discussion_id,
        d.title,
        d.body,
        d.replies,
        d.views,
        d.category,
        d.time_ago,
        d.answered,
        m.id AS author_id,
        m.name AS author_name,
        m.role AS author_role,
        m.avatar_label AS author_avatar,
        m.points AS author_points
      FROM discussions d
      INNER JOIN members m ON m.id = d.author_id
      WHERE d.id = ?
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return _discussionFromMap(rows.first);
  }

  Future<List<DiscussionReply>> getReplies(
    String discussionId, {
    int limit = 100,
  }) async {
    final rows = await _database.db.query(
      'discussion_replies',
      where: 'discussion_id = ?',
      whereArgs: [discussionId],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(_replyFromMap).whereType<DiscussionReply>().toList();
  }

  Future<void> addReply({
    required String discussionId,
    required String authorName,
    required String authorAvatar,
    required String body,
    String? ownerId,
  }) async {
    final id = 'r_${DateTime.now().millisecondsSinceEpoch}';
    await _database.db.insert('discussion_replies', {
      'id': id,
      'discussion_id': discussionId,
      'author_name': authorName,
      'author_avatar': authorAvatar,
      'body': body.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'owner_id': ownerId,
    });
    await _database.db.rawUpdate(
      'UPDATE discussions SET replies = replies + 1 WHERE id = ?',
      [discussionId],
    );
  }

  Future<void> createDiscussion({
    required String title,
    required String body,
    required String category,
    required CommunityMember author,
    String? ownerId,
  }) async {
    final id = 'd_${DateTime.now().millisecondsSinceEpoch}';
    await _database.db.insert('discussions', {
      'id': id,
      'title': title.trim(),
      'body': body.trim(),
      'author_id': author.id,
      'replies': 0,
      'views': 0,
      'category': category,
      'time_ago': 'الآن',
      'answered': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'owner_id': ownerId,
    });
  }

  CommunityMember? _memberFromMap(Map<String, Object?> row) {
    final id = row['id'] as String?;
    final name = row['name'] as String?;
    final role = row['role'] as String?;
    final avatar = row['avatar_label'] as String?;
    if (id == null || name == null || role == null || avatar == null) {
      return null;
    }
    return CommunityMember(
      id: id,
      name: name,
      role: role,
      avatarLabel: avatar,
      points: (row['points'] as num?)?.toInt() ?? 0,
    );
  }

  Course? _courseFromMap(Map<String, Object?> row) {
    final id = row['id'] as String?;
    final title = row['title'] as String?;
    if (id == null || title == null) return null;
    return Course(
      id: id,
      title: title,
      subtitle: (row['subtitle'] as String?) ?? '',
      category: (row['category'] as String?) ?? '',
      instructor: (row['instructor'] as String?) ?? '',
      lessons: (row['lessons_count'] as num?)?.toInt() ?? 0,
      durationHours: (row['duration_hours'] as num?)?.toInt() ?? 0,
      learners: (row['learners'] as num?)?.toInt() ?? 0,
      progress: (row['progress'] as num?)?.toDouble() ?? 0,
      accent: (row['accent'] as num?)?.toInt() ?? 0,
    );
  }

  Lesson? _lessonFromMap(Map<String, Object?> row) {
    final id = row['id'] as String?;
    final title = row['title'] as String?;
    if (id == null || title == null) return null;
    return Lesson(
      id: id,
      title: title,
      minutes: (row['minutes'] as num?)?.toInt() ?? 0,
      completed: ((row['completed'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  FeedPost? _feedPostFromMap(Map<String, Object?> row) {
    final id = row['post_id'] as String?;
    final content = row['content'] as String?;
    final author = CommunityMember(
      id: (row['author_id'] as String?) ?? '',
      name: (row['author_name'] as String?) ?? '',
      role: (row['author_role'] as String?) ?? '',
      avatarLabel: (row['author_avatar'] as String?) ?? '',
      points: (row['author_points'] as num?)?.toInt() ?? 0,
    );
    if (id == null || content == null || author.id.isEmpty) return null;
    return FeedPost(
      id: id,
      content: content,
      timeAgo: (row['time_ago'] as String?) ?? '',
      likes: (row['likes'] as num?)?.toInt() ?? 0,
      comments: (row['comments'] as num?)?.toInt() ?? 0,
      tag: (row['tag'] as String?) ?? '',
      author: author,
    );
  }

  DiscussionTopic? _discussionFromMap(Map<String, Object?> row) {
    final id = row['discussion_id'] as String?;
    final title = row['title'] as String?;
    final body = row['body'] as String?;
    final authorId = row['author_id'] as String?;
    if (id == null || title == null || body == null || authorId == null) {
      return null;
    }
    return DiscussionTopic(
      id: id,
      title: title,
      body: body,
      replies: (row['replies'] as num?)?.toInt() ?? 0,
      views: (row['views'] as num?)?.toInt() ?? 0,
      category: (row['category'] as String?) ?? '',
      timeAgo: (row['time_ago'] as String?) ?? '',
      answered: ((row['answered'] as num?)?.toInt() ?? 0) == 1,
      author: CommunityMember(
        id: authorId,
        name: (row['author_name'] as String?) ?? '',
        role: (row['author_role'] as String?) ?? '',
        avatarLabel: (row['author_avatar'] as String?) ?? '',
        points: (row['author_points'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  DiscussionReply? _replyFromMap(Map<String, Object?> row) {
    final id = row['id'] as String?;
    final discussionId = row['discussion_id'] as String?;
    final body = row['body'] as String?;
    if (id == null || discussionId == null || body == null) return null;
    return DiscussionReply(
      id: id,
      discussionId: discussionId,
      authorName: (row['author_name'] as String?) ?? '',
      authorAvatar: (row['author_avatar'] as String?) ?? '',
      body: body,
    );
  }
}
