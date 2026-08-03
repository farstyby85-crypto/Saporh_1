import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads Supabase credentials from `--dart-define`, `.env.local`, or `.env`.
///
/// Get values from Supabase → Project Settings → API:
/// - Project URL → [url]
/// - anon public → [anonKey]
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

  /// Load order (first value wins): `.env.local` → `.env` → examples (debug only).
  static Future<void> loadEnv() async {
    final chunks = <String>[];

    Future<void> tryAdd(String name, {required bool allowAsset}) async {
      final content = await _readEnvContent(name, allowAsset: allowAsset);
      if (content != null && content.trim().isNotEmpty) {
        chunks.add(content);
      }
    }

    // Host filesystem first (desktop / CI). On web these are skipped.
    await tryAdd('.env.local', allowAsset: false);
    await tryAdd('.env', allowAsset: false);

    if (!kReleaseMode) {
      // Only files declared under pubspec.yaml assets
      await tryAdd('.env.local.example', allowAsset: true);
      await tryAdd('.env.example', allowAsset: true);
    }

    if (chunks.isEmpty) {
      dotenv.loadFromString(envString: '', isOptional: true);
      return;
    }

    try {
      // First file in [chunks] wins for duplicate keys (parser putIfAbsent).
      dotenv.loadFromString(envString: chunks.join('\n'));
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('Supabase env load failed: $error\n$stack');
      }
      dotenv.loadFromString(envString: '', isOptional: true);
    }
  }

  static Future<String?> _readEnvContent(
    String name, {
    required bool allowAsset,
  }) async {
    if (!kIsWeb) {
      try {
        final file = File(name);
        if (await file.exists()) {
          return file.readAsString();
        }
      } catch (error) {
        if (kDebugMode) {
          debugPrint('Env file read skipped ($name): $error');
        }
      }
    }

    if (!allowAsset) return null;

    try {
      return await rootBundle.loadString(name);
    } catch (_) {
      return null;
    }
  }
}
