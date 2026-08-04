import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_fonts.dart';

import '../utils/platform_ui.dart';

import '../app_scope.dart';
import '../mixins/realtime_refresh_mixin.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/async_error_view.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({super.key, required this.course});

  final Course course;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen>
    with RealtimeRefreshMixin {
  late Course _course;
  late Future<List<Lesson>> _lessonsFuture;

  @override
  void initState() {
    super.initState();
    _course = widget.course;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (claimInitialLoad()) {
      _lessonsFuture = AppScope.read(context).getLessonsForCourse(_course.id);
    }
    bindRealtimeRefresh(_onRealtimeTick);
  }

  void _onRealtimeTick() {
    if (!mounted) return;
    setState(() {
      _lessonsFuture = AppScope.read(context).getLessonsForCourse(_course.id);
    });
  }

  @override
  void dispose() {
    unbindRealtimeRefresh(_onRealtimeTick);
    super.dispose();
  }

  Future<void> _enrollOrContinue() async {
    try {
      final repo = AppScope.read(context);
      final ownerId = AppScope.syncRead(context).currentUserId;
      final nextProgress = _course.progress > 0
          ? (_course.progress + 0.1).clamp(0.0, 1.0)
          : 0.1;
      await repo.updateCourseProgress(
        _course.id,
        nextProgress,
        ownerId: ownerId,
      );
      final updated = await repo.getCourse(_course.id);
      if (!mounted) return;
      setState(() {
        if (updated != null) _course = updated;
        _lessonsFuture = repo.getLessonsForCourse(_course.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.deepTeal,
          content: Text(
            widget.course.progress > 0
                ? 'تم حفظ تقدّمك في قاعدة البيانات'
                : 'تم تسجيلك في الدورة وحفظها محلياً',
            style: AppFonts.cairo(fontWeight: FontWeight.w700),
          ),
        ),
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('enrollOrContinue failed: $error\n$stack');
      }
      if (mounted) showAppErrorSnackBar(context);
    }
  }

  Future<void> _toggleLesson(Lesson lesson) async {
    try {
      final repo = AppScope.read(context);
      final ownerId = AppScope.syncRead(context).currentUserId;
      await repo.toggleLessonCompleted(
        lesson.id,
        !lesson.completed,
        ownerId: ownerId,
        courseId: _course.id,
      );
      if (!mounted) return;
      setState(() {
        _lessonsFuture = repo.getLessonsForCourse(_course.id);
      });
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('toggleLesson failed: $error\n$stack');
      }
      if (mounted) showAppErrorSnackBar(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(_course.accent);

    return Scaffold(
      body: GradientBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(PlatformUi.backIcon, size: PlatformUi.isCupertino ? 18 : 24),
              ),
              title: Text(_course.category),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: pagePadding(context, top: 8, bottom: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SoftPanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            height: 140,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [
                                  accent.withValues(alpha: 0.9),
                                  accent,
                                  AppColors.deepTeal,
                                ],
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.play_circle_fill_rounded,
                                size: 56,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _course.title,
                            style: AppFonts.cairo(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _course.subtitle,
                            style: AppFonts.cairo(
                              height: 1.6,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _MetaChip(
                                icon: Icons.person_outline_rounded,
                                label: _course.instructor,
                              ),
                              _MetaChip(
                                icon: Icons.schedule_rounded,
                                label: '${_course.durationHours} ساعات',
                              ),
                              _MetaChip(
                                icon: Icons.groups_rounded,
                                label: '${_course.learners} متعلّم',
                              ),
                              const _MetaChip(
                                icon: Icons.storage_rounded,
                                label: 'SQLite',
                              ),
                            ],
                          ),
                          if (_course.progress > 0) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Text(
                                  'تقدّمك',
                                  style: AppFonts.cairo(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${(_course.progress * 100).round()}%',
                                  style: AppFonts.cairo(
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ProgressBar(
                              value: _course.progress,
                              color: accent,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'الدروس',
                      style: AppFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            FutureBuilder<List<Lesson>>(
              future: _lessonsFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: AsyncErrorView(
                      onRetry: () => setState(() {
                        _lessonsFuture = AppScope.read(context)
                            .getLessonsForCourse(_course.id);
                      }),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.deepTeal,
                        ),
                      ),
                    ),
                  );
                }

                final lessons = snapshot.data!;
                return SliverPadding(
                  padding: pagePadding(context, top: 0, bottom: 28),
                  sliver: SliverList.separated(
                    itemCount: lessons.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final lesson = lessons[index];
                      return SoftPanel(
                        onTap: () => _toggleLesson(lesson),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              lesson.completed
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: lesson.completed
                                  ? AppColors.tealSoft
                                  : AppColors.inkFaint,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lesson.title,
                                    style: AppFonts.cairo(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${lesson.minutes} دقيقة',
                                    style: AppFonts.cairo(
                                      fontSize: 12,
                                      color: AppColors.inkFaint,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.play_arrow_rounded, color: accent),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: pagePadding(context, top: 8, bottom: 12),
          child: FilledButton(
            onPressed: _enrollOrContinue,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.deepTeal,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Text(
              _course.progress > 0 ? 'متابعة التعلّم' : 'الانضمام للدورة',
              style: AppFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.deepTeal),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.deepTeal,
            ),
          ),
        ],
      ),
    );
  }
}
