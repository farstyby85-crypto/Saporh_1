import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

/// Shared empty/error state for FutureBuilder screens.
class AsyncErrorView extends StatelessWidget {
  const AsyncErrorView({
    super.key,
    this.message = 'تعذر تحميل البيانات. حاول مرة أخرى.',
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_tethering_error_rounded,
                size: 42, color: AppColors.coral),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w700,
                color: AppColors.inkMuted,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onRetry,
                child: Text(
                  'إعادة المحاولة',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void showAppErrorSnackBar(BuildContext context, [String? message]) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.coral,
      content: Text(
        message ?? 'حدث خطأ غير متوقع. حاول مرة أخرى.',
        style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
