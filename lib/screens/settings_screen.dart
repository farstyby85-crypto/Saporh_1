import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/contact_config.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../utils/platform_ui.dart';
import '../widgets/common_widgets.dart';
import '../widgets/connectivity_scope.dart';
import '../widgets/snapchat_contact_card.dart';
import '../widgets/responsive.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget page) {
    PlatformUi.push(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final online = ConnectivityScope.read(context).isOnline;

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
              title: const Text('الإعدادات'),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: pagePadding(context, top: 8, bottom: 0),
                child: SoftPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BrandMark(compact: true),
                      const SizedBox(height: 10),
                      Text(
                        'إعدادات سريعة وواضحة لتجربة آمنة وسهلة.',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'القانونية'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 8),
              sliver: SliverList.list(
                children: [
                  _SettingsNavTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'سياسة الخصوصية',
                    subtitle: 'نسخة الويب لمتاجر Apple وGoogle + سناب',
                    onTap: () => _open(context, const PrivacyPolicyScreen()),
                  ),
                  const SizedBox(height: 10),
                  _SettingsNavTile(
                    icon: Icons.public_rounded,
                    title: 'رابط سياسة الخصوصية',
                    subtitle: ContactConfig.privacyPolicyUrl,
                    onTap: () async {
                      // ignore: use_build_context_synchronously
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        final ok = await launchUrl(
                          ContactConfig.privacyPolicyUri,
                          mode: LaunchMode.externalApplication,
                        );
                        if (!ok) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                ContactConfig.privacyPolicyUrl,
                                style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                              ),
                            ),
                          );
                        }
                      } catch (_) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              ContactConfig.privacyPolicyUrl,
                              style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _SettingsNavTile(
                    icon: Icons.gavel_rounded,
                    title: 'الشروط والأحكام',
                    subtitle: 'قواعد استخدام منصة سبوره',
                    onTap: () => _open(context, const TermsOfServiceScreen()),
                  ),
                ],
              ),
            ),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'الصلاحيات والأمان'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 8),
              sliver: SliverList.list(
                children: [
                  SoftPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الصلاحيات المطلوبة حالياً',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• الإنترنت: للمزامنة الاختيارية وفتح روابط الدعم فقط عند الحاجة.\n'
                          '• حالة الشبكة: لإظهار تنبيه واضح عند انقطاع الاتصال.\n'
                          '• لا نطلب الكاميرا أو الموقع أو جهات الاتصال في هذا الإصدار.',
                          style: GoogleFonts.cairo(
                            height: 1.65,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SoftPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'البيانات الحساسة',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• تسجيل الدخول عبر Supabase Auth يُرفق JWT مع كل طلب وWebSocket.\n'
                          '• بدون جلسة يبقى العميل كـ anon والقراءة فقط وفق RLS.\n'
                          '• بيانات التعلّم تُحفظ محلياً على جهازك (SQLite).\n'
                          '• مفاتيح الخدمات السحابية لا تُضمَّن في المستودع وتُمرَّر عبر بيئة آمنة.',
                          style: GoogleFonts.cairo(
                            height: 1.65,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SoftPanel(
                    child: Row(
                      children: [
                        Icon(
                          online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                          color: online ? AppColors.teal : AppColors.coral,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            online
                                ? 'أنت متصل بالإنترنت'
                                : ConnectivityService.offlineShortMessage,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'الدعم'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 28),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    SnapchatContactCard(
                      onTap: () => _open(context, const PrivacyPolicyScreen()),
                    ),
                    const SizedBox(height: 12),
                    SoftPanel(
                      onTap: () => _open(context, const PrivacyPolicyScreen()),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.snapchat,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.chat_bubble_rounded),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مراسلة سناب شات',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${ContactConfig.displayName} · @${ContactConfig.snapchatUsername}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkFaint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.inkFaint,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  const _SettingsNavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.deepTeal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: AppColors.inkFaint),
        ],
      ),
    );
  }
}
