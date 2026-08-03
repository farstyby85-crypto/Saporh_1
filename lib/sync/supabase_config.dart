import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads Supabase credentials from `--dart-define` or `.env`.
class SupabaseConfig {
  const SupabaseConfig._();

  static String get url {
    const fromDefine = String.fromEnvironment('SUPABASE_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    try {
      return dotenv.maybeGet('SUPABASE_URL')?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  static String get anonKey {
    const fromDefine = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (fromDefine.isNotEmpty) return fromDefine;
    try {
      return dotenv.maybeGet('SUPABASE_ANON_KEY')?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  static bool get isConfigured {
    final u = url;
    final k = anonKey;
    return u.isNotEmpty &&
        k.isNotEmpty &&
        !u.contains('YOUR_PROJECT_REF') &&
        !k.contains('YOUR_SUPABASE_ANON_KEY');
  }

  static Future<void> loadEnv() async {
    try {
      await dotenv.load(fileName: '.env', isOptional: true);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Optional .env skipped: $error');
      }
    }

    // Never load .env.example in release — avoids baking template/secrets into UX.
    if (kReleaseMode) return;
    if (url.isNotEmpty && anonKey.isNotEmpty) return;

    try {
      await dotenv.load(fileName: '.env.example', isOptional: true);
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Supabase env template not loaded: $error');
        debugPrint('$stack');
      }
    }
  }
}
