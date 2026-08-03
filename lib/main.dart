import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'database/app_database.dart';
import 'repositories/community_repository.dart';
import 'screens/onboarding_screen.dart';
import 'services/connectivity_service.dart';
import 'sync/supabase_config.dart';
import 'sync/supabase_sync_service.dart';
import 'theme/app_theme.dart';
import 'utils/platform_ui.dart';
import 'widgets/connectivity_gate.dart';
import 'widgets/connectivity_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait-first on phones (iPhone + Android); tablets may still rotate via OS.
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

  await SupabaseConfig.loadEnv();

  final database = AppDatabase.instance;
  await database.init();

  final repository = CommunityRepository(database: database);
  final syncService = SupabaseSyncService(database: database);
  await syncService.initialize();

  final connectivity = ConnectivityService();
  await connectivity.start();

  runApp(
    SaboraApp(
      repository: repository,
      syncService: syncService,
      connectivity: connectivity,
    ),
  );
}

class SaboraApp extends StatelessWidget {
  const SaboraApp({
    super.key,
    required this.repository,
    required this.syncService,
    required this.connectivity,
  });

  final CommunityRepository repository;
  final SupabaseSyncService syncService;
  final ConnectivityService connectivity;

  @override
  Widget build(BuildContext context) {
    return ConnectivityScope(
      service: connectivity,
      child: AppScope(
        repository: repository,
        syncService: syncService,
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
