import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_fonts.dart';

import '../app_scope.dart';
import '../mixins/realtime_refresh_mixin.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../utils/platform_ui.dart';
import '../widgets/async_error_view.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';
import 'course_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RealtimeRefreshMixin {
  late Future<_HomeData> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (claimInitialLoad()) {
      _future = _load();
    }
    bindRealtimeRefresh(_onRealtimeTick);
  }

  void _onRealtimeTick() {
    if (!mounted) return;
    setState(() => _future = _load());
  }

  @override
  void dispose() {
    unbindRealtimeRefresh(_onRealtimeTick);
    super.dispose();
  }

  Future<_HomeData> _load() async {
    final repo = AppScope.read(context);
    final user = await repo.getCurrentUser();
    final courses = await repo.getEnrolledCourses();
    final posts = await repo.getFeedPosts();
    return _HomeData(
      user: user,
      continueCourse: courses.isNotEmpty ? courses.first : null,
      posts: posts,
    );
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_HomeData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AsyncErrorView(
            onRetry: () {
              if (!mounted) return;
              setState(() => _future = _load());
            },
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.deepTeal),
          );
        }

        final data = snapshot.data!;
        return RefreshIndicator(
          color: AppColors.deepTeal,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: pagePadding(context, top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const BrandMark(compact: true),
                            const Spacer(),
                            AvatarBubble(
                              label: data.user.avatarLabel,
                              size: 40,
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'مرحباً، ${data.user.name.split(' ').first}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.cairo(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'واصل تعلّمك وشارك المجتمع اليوم.',
                          style: AppFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (data.continueCourse != null)
                          _ContinueLearningCard(course: data.continueCourse!),
                        if (data.continueCourse != null)
                          const SizedBox(height: 18),
                        _StatsRow(user: data.user),
                      ],
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 22)),
              const SliverToBoxAdapter(
                child: SectionHeader(title: 'نشاط المجتمع'),
              ),
              SliverPadding(
                padding: pagePadding(context, top: 8, bottom: 28),
                sliver: data.posts.isEmpty
                    ? SliverToBoxAdapter(
                        child: SoftPanel(
                          child: Text(
                            'لا يوجد نشاط بعد. ابدأ بالمشاركة في النقاشات.',
                            style: AppFonts.cairo(
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                      )
                    : SliverList.separated(
                        itemCount: data.posts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _FeedPostTile(
                            post: data.posts[index],
                            onLike: () async {
                              try {
                                final ownerId =
                                    AppScope.syncRead(context).currentUserId;
                                await AppScope.read(context).likePost(
                                      data.posts[index].id,
                                      ownerId: ownerId,
                                    );
                                await _refresh();
                              } catch (error, stack) {
                                if (kDebugMode) {
                                  debugPrint('likePost failed: $error\n$stack');
                                }
                                if (context.mounted) {
                                  showAppErrorSnackBar(context);
                                }
                              }
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeData {
  const _HomeData({
    required this.user,
    required this.continueCourse,
    required this.posts,
  });

  final CommunityMember user;
  final Course? continueCourse;
  final List<FeedPost> posts;
}

class _ContinueLearningCard extends StatelessWidget {
  const _ContinueLearningCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      onTap: () {
        PlatformUi.push(context, CourseDetailScreen(course: course));
      },
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'أكمل التعلّم',
                  style: AppFonts.cairo(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${(course.progress * 100).round()}%',
                style: AppFonts.cairo(
                  fontWeight: FontWeight.w800,
                  color: AppColors.teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            course.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.cairo(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'المدرّب: ${course.instructor}',
            style: AppFonts.cairo(
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          ProgressBar(value: course.progress),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.user});

  final CommunityMember user;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('نقاط', '${user.points}'),
      ('دورات', '2'),
      ('مشاركات', '7'),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: SoftPanel(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              child: Column(
                children: [
                  Text(
                    items[i].$2,
                    style: AppFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepTeal,
                    ),
                  ),
                  Text(
                    items[i].$1,
                    style: AppFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FeedPostTile extends StatelessWidget {
  const _FeedPostTile({required this.post, required this.onLike});

  final FeedPost post;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarBubble(label: post.author.avatarLabel, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.cairo(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${post.author.role} · ${post.timeAgo}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.cairo(
                        fontSize: 12,
                        color: AppColors.inkFaint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TagPill(
                    label: post.tag,
                    selected: true,
                    color: AppColors.sky,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post.content,
            style: AppFonts.cairo(
              height: 1.65,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: onLike,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        size: 18,
                        color: AppColors.inkFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${post.likes}',
                        style: AppFonts.cairo(
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 18,
                color: AppColors.inkFaint,
              ),
              const SizedBox(width: 4),
              Text(
                '${post.comments}',
                style: AppFonts.cairo(
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
