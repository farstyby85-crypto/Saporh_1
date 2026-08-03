import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Helpers so Saboora feels native on both iPhone and Android.
abstract final class PlatformUi {
  static bool get isCupertino {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return true;
      default:
        return false;
    }
  }

  static bool get isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// RTL-aware back chevron that matches each platform.
  static IconData get backIcon =>
      isCupertino ? Icons.arrow_forward_ios_rounded : Icons.arrow_forward_rounded;

  static Future<T?> push<T extends Object?>(
    BuildContext context,
    Widget page,
  ) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(builder: (_) => page),
    );
  }

  static Future<T?> replace<T extends Object?, TO extends Object?>(
    BuildContext context,
    Widget page,
  ) {
    return Navigator.of(context).pushReplacement<T, TO>(
      PageRouteBuilder<T>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: page,
        ),
      ),
    );
  }
}

/// Bounce on iOS, clamp on Android — feels right on both phone families.
class SabooraScrollBehavior extends MaterialScrollBehavior {
  const SabooraScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    switch (getPlatform(context)) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        );
      default:
        return const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        );
    }
  }
}
