import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/contact_config.dart';
import '../theme/app_colors.dart';

/// Yellow Snapchat card with scannable Snapcode for support contact.
class SnapchatContactCard extends StatelessWidget {
  const SnapchatContactCard({
    super.key,
    this.onTap,
    this.compact = false,
  });

  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final codeSize = compact ? 120.0 : 168.0;

    final content = Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 20,
        vertical: compact ? 16 : 22,
      ),
      decoration: BoxDecoration(
        color: AppColors.snapchat,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              ContactConfig.snapcodeAsset,
              width: codeSize,
              height: codeSize,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: codeSize,
                height: codeSize,
                color: AppColors.ink,
                alignment: Alignment.center,
                child: const Icon(Icons.qr_code_2_rounded, color: AppColors.snapchat, size: 64),
              ),
            ),
          ),
          SizedBox(height: compact ? 10 : 14),
          Text(
            ContactConfig.displayName,
            style: GoogleFonts.cairo(
              fontSize: compact ? 20 : 24,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '@${ContactConfig.snapchatUsername}',
            style: GoogleFonts.cairo(
              fontSize: compact ? 13 : 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink.withValues(alpha: 0.75),
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 10),
            Text(
              'امسح السناب كود أو اضغط للمراسلة',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink.withValues(alpha: 0.65),
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
