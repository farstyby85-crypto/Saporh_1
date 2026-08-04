import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/platform_ui.dart';

import '../config/contact_config.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'القبول بالشروط',
      'باستخدامك تطبيق سبوره فإنك توافق على هذه الشروط والأحكام. إذا لم توافق، يرجى التوقف عن استخدام التطبيق.',
    ),
    (
      'طبيعة الخدمة',
      'سبوره منصة تعليمية تفاعلية للتعلّم والنقاش ومتابعة المسار الدراسي. قد تتوفر بعض الميزات دون اتصال، والمزامنة السحابية اختيارية عند إعدادها.',
    ),
    (
      'حساب المجتمع والمحتوى',
      'أنت مسؤول عن المحتوى الذي تنشره (أسئلة، ردود، مشاركات). يُمنع نشر محتوى مخالف للآداب أو مسيء أو ينتهك حقوق الآخرين أو يتضمن معلومات مضللة عمداً.',
    ),
    (
      'الاستخدام المقبول',
      'يُسمح باستخدام التطبيق لأغراض تعليمية ومجتمعية مشروعة فقط. يُحظر محاولة اختراق النظام أو إساءة استخدام المزامنة أو انتحال هوية الغير.',
    ),
    (
      'البيانات والخصوصية',
      'تخضع بياناتك لسياسة الخصوصية المنشورة على الويب وداخل التطبيق. لا يطلب سبوره حالياً كلمة مرور دفع أو بيانات بطاقة داخل التطبيق. عند إضافة تسجيل دخول لاحقاً ستُطبَّق حماية مناسبة للبيانات الحساسة.',
    ),
    (
      'الصلاحيات',
      'لا يطلب التطبيق صلاحيات الكاميرا أو الموقع في الإصدار الحالي. يُستخدم الاتصال بالإنترنت فقط عند الحاجة للمزامنة أو فتح روابط الدعم.',
    ),
    (
      'إخلاء المسؤولية التعليمية',
      'المحتوى التعليمي والمجتمعي للمساعدة والتعلّم، ولا يُعد بديلاً عن استشارة مختص عند الحاجة. نبذل جهداً لتحسين الجودة دون ضمان خلو المحتوى من الأخطاء.',
    ),
    (
      'التعديلات',
      'قد نحدّث الشروط عند إضافة ميزات جديدة. استمرارك في استخدام التطبيق بعد التحديث يعني موافقتك على النسخة الأحدث.',
    ),
    (
      'التواصل',
      'للاستفسارات المتعلقة بالشروط أو الخصوصية، استخدم زر مراسلة سناب شات من شاشة سياسة الخصوصية أو الإعدادات.',
    ),
  ];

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
              title: const Text('الشروط والأحكام'),
              actions: [
                IconButton(
                  tooltip: 'فتح على الويب',
                  onPressed: () async {
                    await launchUrl(
                      ContactConfig.termsOfServiceUri,
                      mode: LaunchMode.externalApplication,
                    );
                  },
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
                        'شروط استخدام منصة سبوره التعليمية.',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'آخر تحديث: 3 أغسطس 2026',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        ContactConfig.termsOfServiceUrl,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepTeal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 16, bottom: 28),
              sliver: SliverList.separated(
                itemCount: _sections.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final section = _sections[index];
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
            ),
          ],
        ),
      ),
    );
  }
}
