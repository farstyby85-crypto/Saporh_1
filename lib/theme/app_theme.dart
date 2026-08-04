import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_fonts.dart';

abstract final class AppTheme {
  static const double buttonRadius = 18;
  static const EdgeInsets buttonPadding =
      EdgeInsets.symmetric(vertical: 16, horizontal: 20);

  static ThemeData light() {
    final baseText = AppFonts.cairoTextTheme();
    final colorScheme = ColorScheme.light(
      primary: AppColors.deepTeal,
      onPrimary: AppColors.white,
      secondary: AppColors.amber,
      onSecondary: AppColors.ink,
      tertiary: AppColors.sky,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.coral,
      outline: AppColors.inkFaint.withValues(alpha: 0.35),
    );

    final filledStyle = FilledButton.styleFrom(
      backgroundColor: AppColors.deepTeal,
      foregroundColor: AppColors.white,
      padding: buttonPadding,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(buttonRadius),
      ),
      textStyle: AppFonts.cairo(
        fontWeight: FontWeight.w800,
        fontSize: 16,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.family,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.mintWash,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      // iPhone: Cupertino slide · Android: Material zoom
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: const CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: AppColors.deepTeal,
        barBackgroundColor: Color(0xF0FFFFFF),
        scaffoldBackgroundColor: AppColors.mintWash,
      ),
      textTheme: baseText.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.ink,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        titleTextStyle: AppFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white.withValues(alpha: 0.94),
        indicatorColor: AppColors.mint,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(
          AppFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.deepTeal,
        foregroundColor: AppColors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(style: filledStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.deepTeal,
          padding: buttonPadding,
          side: const BorderSide(color: AppColors.deepTeal),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: AppFonts.cairo(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.teal,
          textStyle: AppFonts.cairo(fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.deepTeal,
        contentTextStyle: AppFonts.cairo(
          fontWeight: FontWeight.w700,
          color: AppColors.white,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.mint,
        selectedColor: AppColors.deepTeal,
        labelStyle: AppFonts.cairo(fontWeight: FontWeight.w600),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        hintStyle: AppFonts.cairo(color: AppColors.inkFaint),
        errorStyle: AppFonts.cairo(
          color: AppColors.coral,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.inkFaint.withValues(alpha: 0.2),
        thickness: 1,
      ),
    );
  }
}
