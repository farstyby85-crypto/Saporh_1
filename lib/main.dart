import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'theme/app_fonts.dart';

import 'app_scope.dart';
import 'config/preview_config.dart';
import 'database/app_database.dart';
import 'repositories/community_repository.dart';
import 'screens/onboarding_screen.dart';
import 'services/connectivity_service.dart';
import 'sync/supabase_auth_service.dart';
import 'sync/supabase_config.dart';
import 'sync/supabase_sync_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'utils/crash_reporter.dart';
import 'utils/platform_ui.dart';
import 'widgets/connectivity_gate.dart';
import 'widgets/connectivity_scope.dart';
import 'widgets/preview_banner.dart';

Future<void> main() async {
  if (CrashReporter.hasRemoteSink) {
    await SentryFlutter.init(
      (options) {
        options.dsn = CrashReporter.sentryDsn;
        options.sendDefaultPii = false;
        options.environment = kReleaseMode ? 'production' : 'debug';
      },
      appRunner: _startApp,
    );
  } else {
    await _startApp();
  }
}

Future<void> _startApp() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = CrashReporter.recordFlutterError;

    PlatformDispatcher.instance.onError = (error, stack) {
      CrashReporter.recordError(error, stack, fatal: true);
      return true;
    };

    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    try {
      await SupabaseConfig.loadEnv();

      final database = AppDatabase.instance;
      await database.init();

      final repository = CommunityRepository(database: database);
      final syncService = SupabaseSyncService(database: database);
      await syncService.initialize();
      final authService = SupabaseAuthService(syncService: syncService);

      final connectivity = ConnectivityService();
      await connectivity.start();

      runApp(
        SaboraApp(
          repository: repository,
          syncService: syncService,
          authService: authService,
          connectivity: connectivity,
        ),
      );
    } catch (error, stack) {
      CrashReporter.recordError(error, stack, fatal: true);
      runApp(_StartupErrorApp(message: error.toString()));
    }
  }, (error, stack) {
    CrashReporter.recordError(error, stack, fatal: true);
  });
}

class SaboraApp extends StatelessWidget {
  const SaboraApp({
    super.key,
    required this.repository,
    required this.syncService,
    required this.authService,
    required this.connectivity,
  });

  final CommunityRepository repository;
  final SupabaseSyncService syncService;
  final SupabaseAuthService authService;
  final ConnectivityService connectivity;

  @override
  Widget build(BuildContext context) {
    return ConnectivityScope(
      service: connectivity,
      child: AppScope(
        repository: repository,
        syncService: syncService,
        authService: authService,
        child: MaterialApp(
          title: PreviewConfig.isPreview ? 'سبوره (تجريبي)' : 'سبوره',
          debugShowCheckedModeBanner: PreviewConfig.isPreview,
          theme: AppTheme.light(),
          scrollBehavior: const SabooraScrollBehavior(),
          locale: const Locale('ar'),
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final clamped = media.copyWith(
              textScaler: media.textScaler.clamp(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.25,
              ),
            );
            return MediaQuery(
              data: clamped,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ScaffoldMessenger(
                  child: PreviewBannerHost(
                    child: ConnectivityGate(
                      service: connectivity,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            );
          },
          home: const OnboardingScreen(),
        ),
      ),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppColors.mintWash,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppColors.coral),
                const SizedBox(height: 16),
                Text(
                  'تعذر تشغيل سبوره',
                  style: AppFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'حدث خطأ أثناء التهيئة. أعد فتح التطبيق. إذا استمر المشكلة أعد تثبيته.',
                  textAlign: TextAlign.center,
                  style: AppFonts.cairo(
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                if (kDebugMode || PreviewConfig.isPreview) ...[
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppFonts.cairo(fontSize: 12, color: AppColors.coral),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
