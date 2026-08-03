import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class DiscussionDetailScreen extends StatelessWidget {
  const DiscussionDetailScreen({super.key, required this.topic});

  final DiscussionTopic topic;

  @override
  Widget build(BuildContext context) {
    final replies = [
      (
        'نورة السبيعي',
        'ن',
        'جرّب تقنية بومودورو: ٢٥ دقيقة تركيز ثم ٥ راحة، وخصّص يوماً واحداً للمراجعة الشاملة.'
      ),
      (
        'أحمد القحطاني',
        'أ',
        'أنصح بتثبيت هدف أسبوعي واحد لكل دورة بدل متابعة الكل يومياً. هذا يقلل التشتت كثيراً.'
      ),
      (
        'سارة الحربي',
        'س',
        'يمكن أيضاً مشاركة جدولك هنا ليحصل على ملاحظات من المجتمع.'
      ),
    ];

    return Scaffold(
      body: GradientBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              title: const Text('تفاصيل النقاش'),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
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
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'الردود (${replies.length})',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              sliver: SliverList.separated(
                itemCount: replies.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final reply = replies[index];
                  return SoftPanel(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AvatarBubble(label: reply.$2, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reply.$1,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                reply.$3,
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
                  decoration: const InputDecoration(
                    hintText: 'اكتب ردّك...',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.deepTeal,
                      content: Text(
                        'تم إرسال الرد (تجريبي)',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                      ),
                    ),
                  );
                },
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
