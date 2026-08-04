import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/platform_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/contact_config.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/connectivity_scope.dart';
import '../widgets/snapchat_contact_card.dart';
import '../widgets/responsive.dart';
import 'terms_of_service_screen.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'مقدمة',
      'تحترم منصة سبوره خصوصيتك. توضح هذه السياسة كيف نجمع البيانات التعليمية والمجتمعية ونستخدمها ونحميها داخل التطبيق.',
    ),
    (
      'البيانات التي نجمعها',
      'قد تشمل: اسم العرض داخل المجتمع، الدورات والتقدّم الدراسي، المنشورات والنقاشات والردود، وإعدادات المزامنة. لا نطلب بيانات بطاقات الدفع داخل التطبيق حالياً.',
    ),
    (
      'التخزين المحلي',
      'تُحفظ بياناتك أولاً على جهازك عبر قاعدة SQLite المحلية (sabora_community.db) لتعمل المنصة دون اتصال.',
    ),
    (
      'المزامنة السحابية',
      'عند تفعيل Supabase، قد تُزامَن البيانات مع خوادم PostgreSQL لتسهيل الوصول من أكثر من جهاز. يمكنك عدم تفعيل المزامنة والبقاء على التخزين المحلي فقط.',
    ),
    (
      'كيف نستخدم البيانات',
      'نستخدم البيانات لعرض تقدّمك التعليمي، تشغيل المجتمع والنقاشات، وتحسين التجربة داخل سبوره. لا نبيع بياناتك الشخصية لأطراف خارجية.',
    ),
    (
      'المشاركة داخل المجتمع',
      'المحتوى الذي تنشره (منشورات، أسئلة، ردود) يظهر للمستخدمين الآخرين في المجتمع وفق طبيعة المنصة التفاعلية.',
    ),
    (
      'حماية البيانات',
      'نتخذ إجراءات تقنية وتنظيمية مناسبة لحماية البيانات، بما في ذلك عزل المفاتيح الحساسة عبر ملفات البيئة وعدم تضمين كلمات السر في المستودع.',
    ),
    (
      'حقوقك',
      'يمكنك طلب الاطلاع على بياناتك أو تصحيحها أو حذف المحتوى الذي نشرته عبر مراسلتنا. سنسعى للرد في أقرب وقت ممكن.',
    ),
    (
      'خصوصية القاصرين',
      'سبوره منصة تعليمية. إذا كان المستخدم دون سن الأهلية القانونية في بلده، يجب استخدام التطبيق بإشراف ولي الأمر أو الجهة التعليمية المسؤولة.',
    ),
    (
      'التحديثات',
      'قد نحدّث هذه السياسة عند إضافة ميزات جديدة. تاريخ آخر تحديث يظهر أعلى الصفحة.',
    ),
  ];

  Future<void> _messageOnSnapchat(BuildContext context) async {
    final connectivity = ConnectivityScope.read(context);
    await connectivity.refresh();
    if (!connectivity.isOnline) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.coral,
            content: Text(
              ConnectivityService.offlineMessage,
              style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
            ),
          ),
        );
      }
      return;
    }

    final deepLink = ContactConfig.snapchatDeepLinkUri;
    final webLink = ContactConfig.snapchatAddUri;

    var opened = false;
    try {
      if (await canLaunchUrl(deepLink)) {
        opened = await launchUrl(deepLink, mode: LaunchMode.externalApplication);
      }
      if (!opened && await canLaunchUrl(webLink)) {
        opened = await launchUrl(webLink, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.coral,
          content: Text(
            'تعذر فتح سناب شات حالياً. تأكد من الاتصال أو افتح الحساب يدوياً: @${ContactConfig.snapchatUsername}',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
  }

  Future<void> _openWebPolicy(BuildContext context) async {
    final uri = ContactConfig.privacyPolicyUri;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.coral,
          content: Text(
            'تعذر فتح الرابط. انسخه يدوياً:\n${ContactConfig.privacyPolicyUrl}',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
              title: const Text('سياسة الخصوصية'),
              actions: [
                IconButton(
                  tooltip: 'فتح على الويب',
                  onPressed: () => _openWebPolicy(context),
                  icon: const Icon(Icons.open_in_browser_rounded),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: pagePadding(context, top: 8, bottom: 0),
                child: SoftPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BrandMark(compact: true),
                      const SizedBox(height: 12),
                      Text(
                        'خصوصيتك جزء من تجربة التعلّم الآمنة في سبوره.',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.6,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'آخر تحديث: 3 أغسطس 2026',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'النسخة العامة على الويب (مطلوبة لمتاجر Apple وGoogle):',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        ContactConfig.privacyPolicyUrl,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepTeal,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _openWebPolicy(context),
                        icon: const Icon(Icons.public_rounded),
                        label: Text(
                          'فتح سياسة الخصوصية على الويب',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _PrivacySections(sections: _sections),
            SliverToBoxAdapter(
              child: Padding(
                padding: pagePadding(context, top: 8, bottom: 28),
                child: SoftPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'تواصل لطلبات الخصوصية',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'راسلنا على سناب شات لأي استفسار متعلق بالبيانات أو حذف الحساب أو المحتوى.',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkMuted,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SnapchatContactCard(
                        onTap: () => _messageOnSnapchat(context),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: () {
                          PlatformUi.push(context, const TermsOfServiceScreen());
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.deepTeal,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'عرض الشروط والأحكام',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => _messageOnSnapchat(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.snapchat,
                          foregroundColor: AppColors.ink,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.chat_bubble_rounded),
                        label: Text(
                          'مراسلة على سناب شات',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacySections extends StatelessWidget {
  const _PrivacySections({required this.sections});

  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: pagePadding(context, top: 16, bottom: 8),
      sliver: SliverList.separated(
        itemCount: sections.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final section = sections[index];
          return SoftPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${index + 1}. ${section.$1}',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepTeal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.$2,
                  style: GoogleFonts.cairo(
                    height: 1.7,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
