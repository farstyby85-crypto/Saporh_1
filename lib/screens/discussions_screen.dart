import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_fonts.dart';

import '../app_scope.dart';
import '../data/sample_data.dart';
import '../mixins/realtime_refresh_mixin.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../utils/platform_ui.dart';
import '../utils/validators.dart';
import '../widgets/async_error_view.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';
import 'discussion_detail_screen.dart';

class DiscussionsScreen extends StatefulWidget {
  const DiscussionsScreen({super.key});

  @override
  State<DiscussionsScreen> createState() => _DiscussionsScreenState();
}

class _DiscussionsScreenState extends State<DiscussionsScreen>
    with RealtimeRefreshMixin {
  String _selected = 'الكل';
  late Future<List<DiscussionTopic>> _future;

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

  Future<List<DiscussionTopic>> _load() {
    return AppScope.read(context).getDiscussions(category: _selected);
  }

  void _select(String category) {
    setState(() {
      _selected = category;
      _future = _load();
    });
  }

  Future<void> _createQuestion() async {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final repo = AppScope.read(context);
    final user = await repo.getCurrentUser();

    if (!mounted) {
      titleController.dispose();
      bodyController.dispose();
      return;
    }
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'سؤال جديد',
                  style: AppFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اكتب سؤالاً واضحاً ليساعدك المجتمع بسرعة.',
                  style: AppFonts.cairo(
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: titleController,
                  validator: AppValidators.discussionTitle,
                  decoration: const InputDecoration(
                    hintText: 'عنوان السؤال',
                    errorMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: bodyController,
                  maxLines: 4,
                  validator: AppValidators.discussionBody,
                  decoration: const InputDecoration(
                    hintText: 'تفاصيل السؤال',
                    errorMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) {
                      return;
                    }
                    try {
                      await repo.createDiscussion(
                        title: titleController.text,
                        body: bodyController.text,
                        category: _selected == 'الكل' ? 'عام' : _selected,
                        author: user,
                        ownerId: AppScope.authRead(context).currentUser?.id,
                      );
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (error, stack) {
                      if (kDebugMode) {
                        debugPrint('createDiscussion failed: $error\n$stack');
                      }
                      if (context.mounted) showAppErrorSnackBar(context);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.deepTeal,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'نشر السؤال',
                    style: AppFonts.cairo(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      titleController.dispose();
      bodyController.dispose();
    });

    if (created == true && mounted) {
      setState(() => _future = _load());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.deepTeal,
          content: Text(
            'تم نشر سؤالك بنجاح.',
            style: AppFonts.cairo(fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createQuestion,
        icon: const Icon(Icons.edit_rounded),
        label: Text(
          'سؤال جديد',
          style: AppFonts.cairo(fontWeight: FontWeight.w800),
        ),
      ),
      body: CustomScrollView(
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
                      'النقاشات',
                      style: AppFonts.cairo(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'اسأل المجتمع، شارك الحلول، وتعلّم معاً.',
                      style: AppFonts.cairo(
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final filter in SampleData.discussionFilters)
                            TagPill(
                              label: filter,
                              selected: _selected == filter,
                              onTap: () => _select(filter),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          FutureBuilder<List<DiscussionTopic>>(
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
                    child:
                        CircularProgressIndicator(color: AppColors.deepTeal),
                  ),
                );
              }

              final topics = snapshot.data!;
              if (topics.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: SoftPanel(
                      child: Text(
                        'لا توجد نقاشات في هذا التصنيف. أنشئ سؤالاً جديداً.',
                        style: AppFonts.cairo(
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: pagePadding(context, top: 16, bottom: 100),
                sliver: SliverList.separated(
                  itemCount: topics.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _DiscussionTile(topic: topics[index]);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DiscussionTile extends StatelessWidget {
  const _DiscussionTile({required this.topic});

  final DiscussionTopic topic;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      onTap: () {
        PlatformUi.push(context, DiscussionDetailScreen(topic: topic));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: TagPill(
                  label: topic.category,
                  selected: true,
                  color: AppColors.sky,
                ),
              ),
              if (topic.answered) ...[
                const SizedBox(width: 4),
                const Flexible(
                  child: TagPill(
                    label: 'تمت الإجابة',
                    selected: true,
                    color: AppColors.tealSoft,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  topic.timeAgo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppFonts.cairo(
                    fontSize: 12,
                    color: AppColors.inkFaint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            topic.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.cairo(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            topic.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.cairo(
              height: 1.55,
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AvatarBubble(label: topic.author.avatarLabel, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  topic.author.name,
                  style: AppFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
              const Icon(Icons.visibility_outlined,
                  size: 16, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              Text(
                '${topic.views}',
                style: AppFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkFaint,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.chat_bubble_outline_rounded,
                  size: 16, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              Text(
                '${topic.replies}',
                style: AppFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
