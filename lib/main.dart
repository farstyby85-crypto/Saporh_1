import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_scope.dart';
import 'database/app_database.dart';
import 'repositories/community_repository.dart';
import 'screens/onboarding_screen.dart';
import 'services/connectivity_service.dart';
import 'sync/supabase_auth_service.dart';
import 'sync/supabase_config.dart';
import 'sync/supabase_sync_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'utils/platform_ui.dart';
import 'widgets/connectivity_gate.dart';
import 'widgets/connectivity_scope.dart';

Future<void> main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (details) {
      if (kDebugMode) {
        FlutterError.presentError(details);
        debugPrint('FlutterError: ${details.exceptionAsString()}');
      }
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      if (kDebugMode) {
        debugPrint('Uncaught async error: $error\n$stack');
      }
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
      if (kDebugMode) {
        debugPrint('Startup failed: $error\n$stack');
      }
      runApp(_StartupErrorApp(message: error.toString()));
    }
  }, (error, stack) {
    if (kDebugMode) {
      debugPrint('Zone error: $error\n$stack');
    }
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
          title: 'سبوره',
          debugShowCheckedModeBanner: false,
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
                  child: ConnectivityGate(
                    service: connectivity,
                    child: child ?? const SizedBox.shrink(),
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
                  style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'حدث خطأ أثناء التهيئة. أعد فتح التطبيق. إذا استمر المشكلة أعد تثبيته.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(fontSize: 12, color: AppColors.coral),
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
