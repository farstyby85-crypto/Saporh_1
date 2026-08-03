import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/sample_data.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'discussion_detail_screen.dart';

class DiscussionsScreen extends StatefulWidget {
  const DiscussionsScreen({super.key});

  @override
  State<DiscussionsScreen> createState() => _DiscussionsScreenState();
}

class _DiscussionsScreenState extends State<DiscussionsScreen> {
  String _selected = 'الكل';

  @override
  Widget build(BuildContext context) {
    final topics = SampleData.discussions.where((topic) {
      return _selected == 'الكل' || topic.category == _selected;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'النقاشات',
                    style: GoogleFonts.cairo(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'اسأل المجتمع، شارك الحلول، وتعلّم معاً.',
                    style: GoogleFonts.cairo(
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
                            onTap: () => setState(() => _selected = filter),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          sliver: SliverList.separated(
            itemCount: topics.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _DiscussionTile(topic: topics[index]);
            },
          ),
        ),
      ],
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
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DiscussionDetailScreen(topic: topic),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TagPill(label: topic.category, selected: true, color: AppColors.sky),
              if (topic.answered) ...[
                const SizedBox(width: 4),
                TagPill(
                  label: 'تمت الإجابة',
                  selected: true,
                  color: AppColors.tealSoft,
                ),
              ],
              const Spacer(),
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
          const SizedBox(height: 10),
          Text(
            topic.title,
            style: GoogleFonts.cairo(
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
            style: GoogleFonts.cairo(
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
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
              Icon(Icons.visibility_outlined,
                  size: 16, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              Text(
                '${topic.views}',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkFaint,
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 16, color: AppColors.inkFaint),
              const SizedBox(width: 4),
              Text(
                '${topic.replies}',
                style: GoogleFonts.cairo(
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
