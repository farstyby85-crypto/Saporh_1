import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/platform_ui.dart';

import '../app_scope.dart';
import '../mixins/realtime_refresh_mixin.dart';
import '../models/models.dart';
import '../repositories/community_repository.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/async_error_view.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';

class DiscussionDetailScreen extends StatefulWidget {
  const DiscussionDetailScreen({super.key, required this.topic});

  final DiscussionTopic topic;

  @override
  State<DiscussionDetailScreen> createState() => _DiscussionDetailScreenState();
}

class _DiscussionDetailScreenState extends State<DiscussionDetailScreen>
    with RealtimeRefreshMixin {
  final _replyController = TextEditingController();
  late Future<List<DiscussionReply>> _repliesFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (claimInitialLoad()) {
      _repliesFuture = AppScope.read(context).getReplies(widget.topic.id);
    }
    bindRealtimeRefresh(_onRealtimeTick);
  }

  void _onRealtimeTick() {
    if (!mounted) return;
    setState(() {
      _repliesFuture = AppScope.read(context).getReplies(widget.topic.id);
    });
  }

  @override
  void dispose() {
    unbindRealtimeRefresh(_onRealtimeTick);
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final error = AppValidators.replyBody(_replyController.text);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.coral,
          content: Text(
            error,
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
        ),
      );
      return;
    }

    try {
      final repo = AppScope.read(context);
      final ownerId = AppScope.authRead(context).currentUser?.id;
      final user = await repo.getCurrentUser();
      await repo.addReply(
        discussionId: widget.topic.id,
        authorName: user.name,
        authorAvatar: user.avatarLabel,
        body: _replyController.text,
        ownerId: ownerId,
      );
      _replyController.clear();
      if (!mounted) return;
      setState(() {
        _repliesFuture = repo.getReplies(widget.topic.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.deepTeal,
          content: Text(
            'تم إرسال ردّك بنجاح.',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
        ),
      );
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('sendReply failed: $error\n$stack');
      }
      if (mounted) showAppErrorSnackBar(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;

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
              title: const Text('تفاصيل النقاش'),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: pagePadding(context, top: 8, bottom: 0),
                child: SoftPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TagPill(
                            label: topic.category,
                            selected: true,
                            color: AppColors.sky,
                          ),
                          if (topic.answered)
                            const TagPill(
                              label: 'تمت الإجابة',
                              selected: true,
                              color: AppColors.tealSoft,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        topic.title,
                        style: GoogleFonts.cairo(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          AvatarBubble(
                            label: topic.author.avatarLabel,
                            size: 36,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                topic.author.name,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                topic.timeAgo,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: AppColors.inkFaint,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        topic.body,
                        style: GoogleFonts.cairo(
                          height: 1.7,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: pagePadding(context, top: 20, bottom: 8),
                child: Text(
                  'الردود',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            FutureBuilder<List<DiscussionReply>>(
              future: _repliesFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: AsyncErrorView(
                      onRetry: () => setState(() {
                        _repliesFuture =
                            AppScope.read(context).getReplies(widget.topic.id);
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

                final replies = snapshot.data!;
                if (replies.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SoftPanel(
                        child: Text(
                          'كن أول من يرد على هذا النقاش.',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: pagePadding(context, top: 0, bottom: 100),
                  sliver: SliverList.separated(
                    itemCount: replies.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final reply = replies[index];
                      return SoftPanel(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AvatarBubble(
                              label: reply.authorAvatar,
                              size: 36,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reply.authorName,
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    reply.body,
                                    style: GoogleFonts.cairo(
                                      height: 1.6,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _replyController,
                  decoration: const InputDecoration(
                    hintText: 'اكتب ردّك...',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _sendReply,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.deepTeal,
                  padding: const EdgeInsets.all(14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
