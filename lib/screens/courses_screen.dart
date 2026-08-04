import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_scope.dart';
import '../data/sample_data.dart';
import '../mixins/realtime_refresh_mixin.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../utils/platform_ui.dart';
import '../widgets/async_error_view.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen>
    with RealtimeRefreshMixin {
  String _selected = 'الكل';
  String _query = '';
  late Future<List<Course>> _future;
  Timer? _searchDebounce;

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

  Future<List<Course>> _load() async {
    final courses =
        await AppScope.read(context).getCourses(category: _selected);
    final q = _query.trim();
    if (q.isEmpty) return courses;
    return courses
        .where(
          (course) =>
              course.title.contains(q) ||
              course.subtitle.contains(q) ||
              course.category.contains(q) ||
              course.instructor.contains(q),
        )
        .toList();
  }

  void _selectCategory(String category) {
    setState(() {
      _selected = category;
      _future = _load();
    });
  }

  void _onSearch(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      setState(() {
        _query = value;
        _future = _load();
      });
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    unbindRealtimeRefresh(_onRealtimeTick);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: pagePadding(context, top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الدورات',
                    style: GoogleFonts.cairo(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'مسارات تعليمية تفاعلية بقيادة المجتمع.',
                    style: GoogleFonts.cairo(
                      color: AppColors.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: _onSearch,
                    decoration: const InputDecoration(
                      hintText: 'ابحث عن دورة...',
                      prefixIcon: Icon(Icons.search_rounded),
                      prefixIconColor: AppColors.inkFaint,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final category in SampleData.categories)
                          TagPill(
                            label: category,
                            selected: _selected == category,
                            onTap: () => _selectCategory(category),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        FutureBuilder<List<Course>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return SliverFillRemaining(
                child: AsyncErrorView(
                  onRetry: () => setState(() => _future = _load()),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.deepTeal),
                ),
              );
            }

            final courses = snapshot.data!;
            if (courses.isEmpty) {
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SoftPanel(
                    child: Text(
                      _query.trim().isEmpty
                          ? 'لا توجد دورات في هذا التصنيف حالياً.'
                          : 'لا توجد نتائج مطابقة لبحثك. جرّب كلمة أخرى.',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                ),
              );
            }

            return _CoursesList(courses: courses);
          },
        ),
      ],
    );
  }
}

class _CoursesList extends StatelessWidget {
  const _CoursesList({required this.courses});

  final List<Course> courses;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: pagePadding(context, top: 16, bottom: 28),
      sliver: SliverList.separated(
        itemCount: courses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _CourseTile(course: courses[index]);
        },
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final accent = Color(course.accent);

    return SoftPanel(
      onTap: () {
        PlatformUi.push(context, CourseDetailScreen(course: course));
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent.withValues(alpha: 0.85), accent],
              ),
            ),
            child: const Icon(Icons.menu_book_rounded, color: AppColors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.category,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                Text(
                  course.title,
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${course.lessons} درساً · ${course.durationHours} ساعات · ${course.learners} متعلّم',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.inkFaint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (course.progress > 0) ...[
                  const SizedBox(height: 10),
                  ProgressBar(value: course.progress, color: accent),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
