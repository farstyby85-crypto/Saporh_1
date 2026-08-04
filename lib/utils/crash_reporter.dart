import 'package:flutter/foundation.dart';

/// Lightweight crash/error sink for release builds.
///
/// Swap the body of [recordError] / [recordFlutterError] to forward into
/// Firebase Crashlytics or Sentry without touching call sites.
class CrashReporter {
  const CrashReporter._();

  static void recordFlutterError(FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
      return;
    }
    // Hook Crashlytics/Sentry here when the project account is ready:
    // FirebaseCrashlytics.instance.recordFlutterFatalError(details);
  }

  static void recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) {
    if (kDebugMode) {
      debugPrint('Error${fatal ? ' (fatal)' : ''}: $error\n$stack');
      return;
    }
    // FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal);
  }
}
