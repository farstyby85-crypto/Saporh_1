import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'database/app_database.dart';
import 'repositories/community_repository.dart';
import 'screens/onboarding_screen.dart';
import 'sync/supabase_config.dart';
import 'sync/supabase_sync_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseConfig.loadEnv();

  final database = AppDatabase.instance;
  await database.init();

  final repository = CommunityRepository(database: database);
  final syncService = SupabaseSyncService(database: database);
  await syncService.initialize();

  runApp(
    SaboraApp(
      repository: repository,
      syncService: syncService,
    ),
  );
}

class SaboraApp extends StatelessWidget {
  const SaboraApp({
    super.key,
    required this.repository,
    required this.syncService,
  });

  final CommunityRepository repository;
  final SupabaseSyncService syncService;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      repository: repository,
      syncService: syncService,
      child: MaterialApp(
        title: 'سبوره',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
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
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const OnboardingScreen(),
      ),
    );
  }
}
