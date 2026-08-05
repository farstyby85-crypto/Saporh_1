import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Crash/error sink for release builds.
///
/// - Debug: prints to console.
/// - Release: persists a ring buffer of recent errors to disk (no secrets).
/// - Remote: when [SENTRY_DSN] is set via `--dart-define` or `.env.local`,
///   events are also sent to Sentry (after [markRemoteReady] from main).
class CrashReporter {
  const CrashReporter._();

  static const _maxEntries = 40;
  static const _fileName = 'sabora_crash_log.jsonl';
  static final Queue<Map<String, Object?>> _buffer = Queue();
  static bool _writing = false;
  static bool _remoteReady = false;

  /// Compile-time DSN from `--dart-define=SENTRY_DSN=...`
  static const sentryDsnDefine = String.fromEnvironment('SENTRY_DSN');

  /// Effective DSN: dart-define wins, then dotenv (`.env.local` / `.env`).
  static String get sentryDsn {
    if (sentryDsnDefine.trim().isNotEmpty) return sentryDsnDefine.trim();
    try {
      return dotenv.maybeGet('SENTRY_DSN')?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  static bool get hasRemoteSink => sentryDsn.isNotEmpty;

  /// Call after [SentryFlutter.init] succeeds so capture paths are live.
  static void markRemoteReady() {
    _remoteReady = hasRemoteSink;
  }

  static bool get isRemoteReady => _remoteReady;

  static void recordFlutterError(FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
    } else {
      _persist(
        kind: 'flutter',
        error: details.exceptionAsString(),
        stack: details.stack?.toString(),
        fatal: true,
      );
    }
    if (_remoteReady) {
      Sentry.captureException(
        details.exception,
        stackTrace: details.stack,
        hint: Hint.withMap({'kind': 'flutter'}),
      );
    }
  }

  static void recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) {
    if (kDebugMode) {
      debugPrint('Error${fatal ? ' (fatal)' : ''}: $error\n$stack');
    } else {
      _persist(
        kind: fatal ? 'fatal' : 'error',
        error: error.toString(),
        stack: stack.toString(),
        fatal: fatal,
      );
    }
    if (_remoteReady) {
      Sentry.captureException(
        error,
        stackTrace: stack,
        hint: Hint.withMap({'fatal': fatal}),
      );
    }
  }

  static void _persist({
    required String kind,
    required String error,
    String? stack,
    required bool fatal,
  }) {
    final entry = <String, Object?>{
      'ts': DateTime.now().toUtc().toIso8601String(),
      'kind': kind,
      'fatal': fatal,
      'error': _redact(_truncate(error, 2000)),
      if (stack != null) 'stack': _redact(_truncate(stack, 8000)),
    };
    _buffer.addLast(entry);
    while (_buffer.length > _maxEntries) {
      _buffer.removeFirst();
    }
    // Fire-and-forget disk write; never throw into the error zone.
    _flushToDisk();
  }

  static Future<void> _flushToDisk() async {
    if (kIsWeb || _writing) return;
    _writing = true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, _fileName));
      final lines = _buffer.map(jsonEncode).join('\n');
      await file.writeAsString('$lines\n', flush: true);
    } catch (_) {
      // Swallow — crash reporting must never crash.
    } finally {
      _writing = false;
    }
  }

  /// Reads persisted crash lines (for support / future upload).
  static Future<List<String>> readPersistedLines() async {
    if (kIsWeb) return const [];
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, _fileName));
      if (!await file.exists()) return const [];
      final text = await file.readAsString();
      return text
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _truncate(String value, int max) {
    if (value.length <= max) return value;
    return '${value.substring(0, max)}…';
  }

  /// Strip common secret-looking tokens before disk write.
  static String _redact(String value) {
    return value
        .replaceAll(
          RegExp(
            r'(password|passwd|token|authorization|apikey|api_key)\s*[:=]\s*\S+',
            caseSensitive: false,
          ),
          r'$1=[REDACTED]',
        )
        .replaceAll(
          RegExp(r'eyJ[a-zA-Z0-9_-]+\.[a-zA-Z0-9_-]+\.[a-zA-Z0-9_-]+'),
          '[JWT_REDACTED]',
        );
  }
}
