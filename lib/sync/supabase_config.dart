import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads Supabase **client** credentials from `--dart-define`, `.env.local`, or `.env`.
///
/// Get values from Supabase → Project Settings → API:
/// - Project URL → [url]
/// - anon / publishable → [anonKey]
///
/// Server secrets (`service_role`, `DATABASE_URL`) belong in `.env.server` only —
/// see `docs/server-env.md`. This class never loads `.env.server` and rejects
/// any key that looks like a service_role credential.
///
/// Production publishable defaults keep release builds configured even when
/// dart-define / filesystem env files are omitted.
class SupabaseConfig {
  const SupabaseConfig._();

  static const productionUrl =
      'https://rpcdbplmlfryajoonyzb.supabase.co';
  static const productionAnonKey =
      'sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad';

  /// Filenames that must never be loaded into the Flutter client.
  static const _forbiddenEnvFiles = <String>{
    '.env.server',
    'server/.env',
  };

  static String get url {
    const fromDefine = String.fromEnvironment('SUPABASE_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    try {
      final fromEnv = dotenv.maybeGet('SUPABASE_URL')?.trim() ?? '';
      if (fromEnv.isNotEmpty) return fromEnv;
    } catch (_) {}
    return productionUrl;
  }

  static String get anonKey {
    const fromDefine = String.fromEnvironment('SUPABASE_ANON_KEY');
    var fromEnv = '';
    try {
      fromEnv = dotenv.maybeGet('SUPABASE_ANON_KEY')?.trim() ?? '';
    } catch (_) {}

    for (final key in <String>[fromDefine, fromEnv, productionAnonKey]) {
      if (key.isEmpty) continue;
      if (looksLikeServiceRoleKey(key)) {
        if (kDebugMode) {
          debugPrint(
            'SupabaseConfig: رفض مفتاح service_role في مسار العميل. '
            'استخدم .env.server على الخادم فقط.',
          );
        }
        continue;
      }
      return key;
    }
    return '';
  }

  static bool get isConfigured {
    final u = url;
    final k = anonKey;
    return u.isNotEmpty &&
        k.isNotEmpty &&
        !u.contains('YOUR_PROJECT_REF') &&
        !k.contains('YOUR_SUPABASE_ANON_KEY');
  }

  /// True if [key] appears to be a Supabase service_role secret.
  @visibleForTesting
  static bool looksLikeServiceRoleKey(String key) {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    if (lower.contains('service_role')) return true;
    if (lower.startsWith('sb_secret_')) return true;

    // Legacy JWT: decode payload and check role claim.
    final parts = trimmed.split('.');
    if (parts.length >= 2) {
      try {
        final payload = utf8.decode(base64Url.decode(_padBase64(parts[1])));
        if (payload.contains('"role":"service_role"') ||
            payload.contains('"role": "service_role"')) {
          return true;
        }
      } catch (_) {
        // Not a JWT — ignore.
      }
    }
    return false;
  }

  static String _padBase64(String value) {
    final mod = value.length % 4;
    if (mod == 0) return value;
    return value + ('=' * (4 - mod));
  }

  /// Load order (first value wins): `.env.local` → `.env` → examples (debug).
  /// Never loads `.env.server`. Release falls back to production publishable keys.
  static Future<void> loadEnv() async {
    final chunks = <String>[];

    Future<void> tryAdd(String name, {required bool allowAsset}) async {
      if (_forbiddenEnvFiles.contains(name)) {
        if (kDebugMode) {
          debugPrint('SupabaseConfig: تخطّي ملف أسرار خادم محظور ($name)');
        }
        return;
      }
      final content = await _readEnvContent(name, allowAsset: allowAsset);
      if (content != null && content.trim().isNotEmpty) {
        chunks.add(_stripServerOnlyKeys(content));
      }
    }

    // Host filesystem first (desktop / CI). On web these are skipped.
    await tryAdd('.env.local', allowAsset: false);
    await tryAdd('.env', allowAsset: false);

    // Examples are safe (publishable key only) — load in release too so
    // packaged builds without dart-define still configure Supabase.
    await tryAdd('.env.local.example', allowAsset: true);
    await tryAdd('.env.example', allowAsset: true);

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

    _assertNoServerSecretsInDotenv();
  }

  /// Drop server-only keys if a developer accidentally pasted them into client env.
  static String _stripServerOnlyKeys(String content) {
    // SENTRY_DSN is a client ingest URL (safe to ship) — allow in .env.local.
    const banned = <String>{
      'SUPABASE_SERVICE_ROLE_KEY',
      'DATABASE_URL',
      'SUPABASE_JWT_SECRET',
      'ADMIN_WEBHOOK_SECRET',
    };
    final out = StringBuffer();
    for (final line in content.split('\n')) {
      final trimmed = line.trimLeft();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        out.writeln(line);
        continue;
      }
      final eq = trimmed.indexOf('=');
      if (eq <= 0) {
        out.writeln(line);
        continue;
      }
      var key = trimmed.substring(0, eq).trim();
      if (key.startsWith('export ')) {
        key = key.substring(7).trim();
      }
      if (banned.contains(key)) {
        if (kDebugMode) {
          debugPrint(
            'SupabaseConfig: تجاهل المفتاح السري للخادم "$key" في ملف عميل.',
          );
        }
        continue;
      }
      out.writeln(line);
    }
    return out.toString();
  }

  static void _assertNoServerSecretsInDotenv() {
    try {
      for (final key in const [
        'SUPABASE_SERVICE_ROLE_KEY',
        'DATABASE_URL',
        'SUPABASE_JWT_SECRET',
      ]) {
        final value = dotenv.maybeGet(key);
        if (value != null && value.trim().isNotEmpty) {
          dotenv.env.remove(key);
          if (kDebugMode) {
            debugPrint('SupabaseConfig: أُزيل $key من بيئة العميل وقت التشغيل.');
          }
        }
      }
      final anon = dotenv.maybeGet('SUPABASE_ANON_KEY');
      if (anon != null && looksLikeServiceRoleKey(anon)) {
        dotenv.env.remove('SUPABASE_ANON_KEY');
        if (kDebugMode) {
          debugPrint(
            'SupabaseConfig: أُزيل SUPABASE_ANON_KEY لأنه يبدو service_role.',
          );
        }
      }
    } catch (_) {}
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
