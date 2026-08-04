import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/preview_config.dart';
import '../theme/app_colors.dart';

/// Thin top strip shown only when [PreviewConfig.isPreview] is true.
class PreviewBannerHost extends StatelessWidget {
  const PreviewBannerHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!PreviewConfig.isPreview) return child;

    return Column(
      children: [
        Material(
          color: const Color(0xFFB45309),
          elevation: 2,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  const Icon(
                    Icons.science_outlined,
                    color: AppColors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      PreviewConfig.bannerText,
                      style: GoogleFonts.cairo(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
