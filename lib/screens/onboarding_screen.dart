import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../utils/platform_ui.dart';
import '../widgets/common_widgets.dart';
import '../widgets/responsive.dart';
import 'privacy_policy_screen.dart';
import 'shell_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _enter() {
    PlatformUi.replace(context, const ShellScreen());
  }

  @override
  Widget build(BuildContext context) {
    final compact = isCompactPhone(context);
    final logoSize = compact ? 108.0 : 140.0;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 16 : 24,
              compact ? 16 : 28,
              compact ? 16 : 24,
              compact ? 16 : 24,
            ),
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: IntrinsicHeight(
                          child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BrandMark(compact: true),
                    SizedBox(height: compact ? 12 : 18),
                    Center(
                      child: Hero(
                        tag: 'saboora-logo',
                        child: ClipOval(
                          child: Image.asset(
                            BrandMark.logoAsset,
                            width: logoSize,
                            height: logoSize,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 18),
                    Text(
                      'ابدأ خلال ثوانٍ',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        color: AppColors.ink,
                        fontSize: compact ? 22 : 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'سبوره: مجتمع تعليمي تفاعلي للتعلّم والنقاش ومتابعة مسارك الدراسي بسهولة.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        height: 1.65,
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 18),
                    const SoftPanel(
                      child: Column(
                        children: [
                          _QuickTip(
                            step: '1',
                            title: 'الرئيسية',
                            subtitle: 'شاهد نشاط المجتمع وتابع دورتك الحالية',
                          ),
                          SizedBox(height: 10),
                          _QuickTip(
                            step: '2',
                            title: 'الدورات',
                            subtitle: 'اختر مساراً وتعلّم درساً بدروس',
                          ),
                          SizedBox(height: 10),
                          _QuickTip(
                            step: '3',
                            title: 'النقاشات',
                            subtitle: 'اسأل المجتمع أو أجب عن سؤال',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _enter,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.deepTeal,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        'ابدأ الآن',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        PlatformUi.push(context, const PrivacyPolicyScreen());
                      },
                      child: Text(
                        'الخصوصية · الشروط · سناب شات',
                        style: GoogleFonts.cairo(
                          color: AppColors.teal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickTip extends StatelessWidget {
  const _QuickTip({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  final String step;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.mint,
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              color: AppColors.deepTeal,
            ),
          ),
        ),
        const SizedBox(width: 10),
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
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
