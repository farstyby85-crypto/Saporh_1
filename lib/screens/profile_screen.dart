import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_scope.dart';
import '../mixins/realtime_refresh_mixin.dart';
import '../models/models.dart';
import '../services/connectivity_service.dart';
import '../sync/supabase_config.dart';
import '../theme/app_colors.dart';
import '../utils/platform_ui.dart';
import '../utils/validators.dart';
import '../widgets/async_error_view.dart';
import '../widgets/common_widgets.dart';
import '../widgets/connectivity_scope.dart';
import '../widgets/responsive.dart';
import 'privacy_policy_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with RealtimeRefreshMixin {
  late Future<_ProfileData> _future;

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

  Future<_ProfileData> _load() async {
    final repo = AppScope.read(context);
    final user = await repo.getCurrentUser();
    final enrolled = await repo.getEnrolledCourses();
    return _ProfileData(user: user, enrolled: enrolled);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ProfileData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AsyncErrorView(
            onRetry: () => setState(() => _future = _load()),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.deepTeal),
          );
        }

        final data = snapshot.data!;
        final user = data.user;
        final enrolled = data.enrolled;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: pagePadding(context, top: 12, bottom: 0),
                  child: SoftPanel(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        AvatarBubble(
                          label: user.avatarLabel,
                          size: 84,
                          color: AppColors.deepTeal,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          user.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'البيانات محفوظة محلياً عبر SQLite',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.teal,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _ProfileStat(
                              label: 'النقاط',
                              value: '${user.points}',
                            ),
                            _ProfileStat(
                              label: 'الدورات',
                              value: '${enrolled.length}',
                            ),
                            const _ProfileStat(label: 'الشارات', value: '5'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'دوراتي الحالية'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 8),
              sliver: enrolled.isEmpty
                  ? SliverToBoxAdapter(
                      child: SoftPanel(
                        child: Text(
                          'لم تسجّل في أي دورة بعد.',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    )
                  : SliverList.separated(
                      itemCount: enrolled.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final course = enrolled[index];
                        return SoftPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                course.title,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ProgressBar(
                                value: course.progress,
                                color: Color(course.accent),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${(course.progress * 100).round()}% مكتمل',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'الحساب السحابي والمزامنة'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 8),
              sliver: SliverToBoxAdapter(
                child: _AuthAndSyncPanel(onChanged: () {
                  setState(() => _future = _load());
                }),
              ),
            ),
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'الخصوصية والدعم'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 8),
              sliver: SliverList.list(
                children: [
                  SoftPanel(
                    onTap: () {
                      PlatformUi.push(context, const SettingsScreen());
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.mint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.settings_rounded,
                            color: AppColors.deepTeal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الإعدادات',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'الصلاحيات · الأمان · الشروط · الخصوصية',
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
                  const SizedBox(height: 10),
                  SoftPanel(
                    onTap: () {
                      PlatformUi.push(context, const PrivacyPolicyScreen());
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.mint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.privacy_tip_outlined,
                            color: AppColors.deepTeal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سياسة الخصوصية',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'و زر مراسلة على سناب شات',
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
            const SliverToBoxAdapter(
              child: SectionHeader(title: 'إعدادات سريعة'),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 8, bottom: 28),
              sliver: SliverList.list(
                children: const [
                  _SettingsTile(
                    icon: Icons.storage_rounded,
                    title: 'قاعدة محلية',
                    subtitle: 'SQLite · sabora_community.db',
                  ),
                  SizedBox(height: 10),
                  _SettingsTile(
                    icon: Icons.cloud_outlined,
                    title: 'قاعدة سحابية',
                    subtitle: 'PostgreSQL عبر Supabase',
                  ),
                  SizedBox(height: 10),
                  _SettingsTile(
                    icon: Icons.language_rounded,
                    title: 'اللغة',
                    subtitle: 'العربية (RTL)',
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileData {
  const _ProfileData({required this.user, required this.enrolled});

  final CommunityMember user;
  final List<Course> enrolled;
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.deepTeal,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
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

class _AuthAndSyncPanel extends StatefulWidget {
  const _AuthAndSyncPanel({required this.onChanged});

  final VoidCallback onChanged;

  @override
  State<_AuthAndSyncPanel> createState() => _AuthAndSyncPanelState();
}

class _AuthAndSyncPanelState extends State<_AuthAndSyncPanel> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  bool _syncing = false;
  bool _registerMode = false;
  String? _lastSync;
  String? _status;

  bool _lastSyncLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lastSyncLoaded) return;
    _lastSyncLoaded = true;
    _loadLastSync();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadLastSync() async {
    final value = await AppScope.syncRead(context).lastSyncAt();
    if (!mounted) return;
    setState(() => _lastSync = value);
  }

  Future<void> _submitAuth() async {
    if (!_formKey.currentState!.validate()) return;
    final connectivity = ConnectivityScope.read(context);
    await connectivity.refresh();
    if (!mounted) return;
    if (!connectivity.isOnline) {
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
      return;
    }

    setState(() => _busy = true);
    final auth = AppScope.authRead(context);
    final result = _registerMode
        ? await auth.signUp(
            email: _emailController.text,
            password: _passwordController.text,
            isOnline: () => connectivity.isOnline,
          )
        : await auth.signIn(
            email: _emailController.text,
            password: _passwordController.text,
            isOnline: () => connectivity.isOnline,
          );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = result.message;
    });
    widget.onChanged();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: result.success ? AppColors.deepTeal : AppColors.coral,
        content: Text(
          result.message,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    final result = await AppScope.authRead(context).signOut();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = result.message;
    });
    widget.onChanged();
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    final sync = AppScope.syncRead(context);
    final connectivity = ConnectivityScope.read(context);
    await connectivity.refresh();
    final result = await sync.syncNow(isOnline: () => connectivity.isOnline);
    if (!mounted) return;
    setState(() => _syncing = false);
    await _loadLastSync();
    if (!mounted) return;
    widget.onChanged();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: result.success ? AppColors.deepTeal : AppColors.coral,
        content: Text(
          result.success
              ? '${result.message}\nرفع: ${result.pushed} · سحب: ${result.pulled}'
              : result.message,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final configured = SupabaseConfig.isConfigured;
    final signedIn = AppScope.authRead(context).isSignedIn;
    final email = AppScope.authRead(context).currentUser?.email;
    final statusText = _status ??
        (signedIn
            ? 'مسجّل · JWT نشط للمزامنة و Realtime'
            : 'غير مسجّل · الطلبات كـ anon (القراءة فقط)');

    return SoftPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            configured
                ? (signedIn
                    ? 'جلسة نشطة: ${email ?? "مستخدم"}'
                    : 'يلزم تسجيل الدخول لإرفاق JWT مع الكتابة و WebSocket')
                : 'أضف مفاتيح Supabase في .env.local أو عبر --dart-define',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w700,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            statusText,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: signedIn ? AppColors.teal : AppColors.inkFaint,
            ),
          ),
          if (_lastSync != null) ...[
            const SizedBox(height: 4),
            Text(
              'آخر مزامنة: $_lastSync',
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkFaint,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!signedIn && configured) ...[
            AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: AppValidators.email,
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        labelStyle: GoogleFonts.cairo(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      textDirection: TextDirection.ltr,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      validator: AppValidators.password,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        labelStyle: GoogleFonts.cairo(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submitAuth,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.deepTeal,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _busy
                    ? 'جاري التحقق...'
                    : (_registerMode ? 'إنشاء حساب' : 'تسجيل الدخول'),
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _registerMode = !_registerMode),
              child: Text(
                _registerMode
                    ? 'لديك حساب؟ سجّل الدخول'
                    : 'حساب جديد للمزامنة الكتابية',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          if (signedIn) ...[
            OutlinedButton.icon(
              onPressed: _busy ? null : _signOut,
              icon: const Icon(Icons.logout_rounded),
              label: Text(
                'تسجيل الخروج',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
          ],
          FilledButton.icon(
            onPressed: (_syncing || !configured) ? null : _sync,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.deepTeal,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.sync_rounded),
            label: Text(
              _syncing
                  ? 'جاري المزامنة...'
                  : (signedIn
                      ? 'مزامنة الآن (JWT + Realtime)'
                      : 'سحب عام / يلزم دخول للكتابة'),
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

