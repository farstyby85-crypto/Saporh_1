import 'package:flutter/material.dart';

/// Bundled Cairo typeface — no runtime network fetch.
abstract final class AppFonts {
  static const family = 'Cairo';

  static TextStyle cairo({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    FontStyle? fontStyle,
    TextBaseline? textBaseline,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
      fontStyle: fontStyle,
      textBaseline: textBaseline,
      foreground: foreground,
      background: background,
      shadows: shadows,
    );
  }

  static TextTheme cairoTextTheme([TextTheme? base]) {
    final source = base ?? ThemeData.light().textTheme;
    return source.apply(fontFamily: family);
  }
}
