import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'database/app_database.dart';
import 'repositories/community_repository.dart';
import 'screens/onboarding_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.instance;
  await database.init();
  final repository = CommunityRepository(database: database);

  runApp(SaboraApp(repository: repository));
}

class SaboraApp extends StatelessWidget {
  const SaboraApp({super.key, required this.repository});

  final CommunityRepository repository;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      repository: repository,
      child: MaterialApp(
        title: 'صبورا',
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

/// Shown while the database is opening (used by tests/helpers if needed).
class DatabaseLoadingScreen extends StatelessWidget {
  const DatabaseLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.mintWash,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.deepTeal),
        ),
      ),
    );
  }
}
