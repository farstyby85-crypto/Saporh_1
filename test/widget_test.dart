import 'package:flutter_test/flutter_test.dart';
import 'package:sabora/database/app_database.dart';
import 'package:sabora/repositories/community_repository.dart';
import 'package:sabora/sync/supabase_config.dart';
import 'package:sabora/sync/supabase_sync_service.dart';
import 'package:sabora/utils/validators.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  test('SQLite database seeds and persists community data', () async {
    final db = AppDatabase.instance;
    await db.init(inMemory: true);
    final repo = CommunityRepository(database: db);

    final courses = await repo.getCourses();
    final user = await repo.getCurrentUser();
    final posts = await repo.getFeedPosts();
    final discussions = await repo.getDiscussions();
    final lessons = await repo.getLessonsForCourse('c1');

    expect(user.name, contains('فارس'));
    expect(courses.length, greaterThanOrEqualTo(4));
    expect(posts, isNotEmpty);
    expect(discussions, isNotEmpty);
    expect(lessons, isNotEmpty);

    final before = posts.first.likes;
    final likedOnce = await repo.likePost(posts.first.id, ownerId: 'test-user');
    expect(likedOnce, isTrue);
    final likedAgain = await repo.likePost(posts.first.id, ownerId: 'test-user');
    expect(likedAgain, isFalse);
    final liked = await repo.getFeedPosts();
    expect(liked.first.likes, before + 1);

    await repo.updateCourseProgress('c1', 0.8, ownerId: 'test-user');
    final course = await repo.getCourse('c1');
    expect(course!.progress, closeTo(0.8, 0.001));
    final progressRows = await db.db.query(
      'user_course_progress',
      where: 'owner_id = ? AND course_id = ?',
      whereArgs: ['test-user', 'c1'],
    );
    expect(progressRows, isNotEmpty);

    await repo.addReply(
      discussionId: discussions.first.id,
      authorName: user.name,
      authorAvatar: user.avatarLabel,
      body: 'رد تجريبي من الاختبار',
    );
    final replies = await repo.getReplies(discussions.first.id);
    expect(replies.any((r) => r.body.contains('تجريبي')), isTrue);
  });

  test('Supabase production defaults keep client configured', () {
    expect(SupabaseConfig.isConfigured, isTrue);
    expect(SupabaseConfig.url, contains('supabase.co'));
    expect(SupabaseConfig.anonKey, startsWith('sb_publishable_'));
  });

  test('Realtime tick notifier exists for UI refresh wiring', () {
    final sync = SupabaseSyncService(database: AppDatabase.instance);
    expect(sync.realtimeTick.value, 0);
  });

  test('Clear Arabic validators cover common form errors', () {
    expect(AppValidators.email(null), 'يرجى إدخال البريد الإلكتروني');
    expect(AppValidators.email('bad-email'), 'يرجى إدخال بريد إلكتروني صالح');
    expect(AppValidators.email('user@sabora.app'), isNull);
    expect(AppValidators.password('123'), contains('8'));
    expect(AppValidators.password('secret12'), isNull);
    expect(AppValidators.password('password'), contains('رقم'));
    expect(
      AppValidators.discussionTitle('abc'),
      'يرجى إدخال عنوان السؤال بحد أدنى 5 أحرف',
    );
    expect(AppValidators.replyBody(''), 'يرجى إدخال نص الرد');
  });

  test('Supabase sync returns clear offline message when disconnected', () async {
    final db = AppDatabase.instance;
    await db.init(inMemory: true);
    final sync = SupabaseSyncService(database: db);

    final result = await sync.syncNow(isOnline: () => false);
    expect(result.success, isFalse);
    expect(result.message, contains('لا يوجد اتصال بالإنترنت'));
  });

  test('Auth required message constant is Arabic and actionable', () {
    expect(
      SupabaseSyncService.authRequiredMessage,
      contains('JWT'),
    );
  });
}
