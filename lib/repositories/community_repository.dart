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
    return _memberFromMap(rows.first);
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
    return rows.map(_courseFromMap).toList();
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
    return rows.map(_courseFromMap).toList();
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
    return rows.map(_lessonFromMap).toList();
  }

  Future<void> updateCourseProgress(String courseId, double progress) async {
    await _database.db.update(
      'courses',
      {'progress': progress.clamp(0.0, 1.0)},
      where: 'id = ?',
      whereArgs: [courseId],
    );
  }

  Future<void> toggleLessonCompleted(String lessonId, bool completed) async {
    await _database.db.update(
      'lessons',
      {'completed': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [lessonId],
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

    return rows
        .map(
          (row) => FeedPost(
            id: row['post_id']! as String,
            content: row['content']! as String,
            timeAgo: row['time_ago']! as String,
            likes: row['likes']! as int,
            comments: row['comments']! as int,
            tag: row['tag']! as String,
            author: CommunityMember(
              id: row['author_id']! as String,
              name: row['author_name']! as String,
              role: row['author_role']! as String,
              avatarLabel: row['author_avatar']! as String,
              points: row['author_points']! as int,
            ),
          ),
        )
        .toList();
  }

  Future<void> likePost(String postId) async {
    await _database.db.rawUpdate(
      'UPDATE posts SET likes = likes + 1 WHERE id = ?',
      [postId],
    );
  }

  Future<List<DiscussionTopic>> getDiscussions({
    String category = 'الكل',
    int limit = 50,
  }) async {
    final filter = category == 'الكل'
        ? ''
        : 'WHERE d.category = ?';
    final args = category == 'الكل' ? <Object>[limit] : <Object>[category, limit];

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

    return rows
        .map(
          (row) => DiscussionTopic(
            id: row['discussion_id']! as String,
            title: row['title']! as String,
            body: row['body']! as String,
            replies: row['replies']! as int,
            views: row['views']! as int,
            category: row['category']! as String,
            timeAgo: row['time_ago']! as String,
            answered: (row['answered']! as int) == 1,
            author: CommunityMember(
              id: row['author_id']! as String,
              name: row['author_name']! as String,
              role: row['author_role']! as String,
              avatarLabel: row['author_avatar']! as String,
              points: row['author_points']! as int,
            ),
          ),
        )
        .toList();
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
    final row = rows.first;
    return DiscussionTopic(
      id: row['discussion_id']! as String,
      title: row['title']! as String,
      body: row['body']! as String,
      replies: row['replies']! as int,
      views: row['views']! as int,
      category: row['category']! as String,
      timeAgo: row['time_ago']! as String,
      answered: (row['answered']! as int) == 1,
      author: CommunityMember(
        id: row['author_id']! as String,
        name: row['author_name']! as String,
        role: row['author_role']! as String,
        avatarLabel: row['author_avatar']! as String,
        points: row['author_points']! as int,
      ),
    );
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
    return rows
        .map(
          (row) => DiscussionReply(
            id: row['id']! as String,
            discussionId: row['discussion_id']! as String,
            authorName: row['author_name']! as String,
            authorAvatar: row['author_avatar']! as String,
            body: row['body']! as String,
          ),
        )
        .toList();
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

  CommunityMember _memberFromMap(Map<String, Object?> row) {
    return CommunityMember(
      id: row['id']! as String,
      name: row['name']! as String,
      role: row['role']! as String,
      avatarLabel: row['avatar_label']! as String,
      points: row['points']! as int,
    );
  }

  Course _courseFromMap(Map<String, Object?> row) {
    return Course(
      id: row['id']! as String,
      title: row['title']! as String,
      subtitle: row['subtitle']! as String,
      category: row['category']! as String,
      instructor: row['instructor']! as String,
      lessons: row['lessons_count']! as int,
      durationHours: row['duration_hours']! as int,
      learners: row['learners']! as int,
      progress: (row['progress']! as num).toDouble(),
      accent: row['accent']! as int,
    );
  }

  Lesson _lessonFromMap(Map<String, Object?> row) {
    return Lesson(
      id: row['id']! as String,
      title: row['title']! as String,
      minutes: row['minutes']! as int,
      completed: (row['completed']! as int) == 1,
    );
  }
}
