import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public contact channels for سبوره / Saporh.
class ContactConfig {
  const ContactConfig._();

  /// Display name shown on Snapchat.
  static const displayName = 'Saporh';

  /// Snapcode image asset (scan to add).
  static const snapcodeAsset = 'assets/branding/snapcode_fmd268267.png';

  /// Yellow share-style card with snapcode + username.
  static const snapchatCardAsset = 'assets/branding/snapchat_card.png';

  /// Snapchat username for privacy/support messaging.
  /// Override with `--dart-define=SNAPCHAT_USERNAME=your_snap` or `.env`.
  static String get snapchatUsername {
    const fromDefine = String.fromEnvironment('SNAPCHAT_USERNAME');
    if (fromDefine.isNotEmpty) return fromDefine;
    try {
      final fromEnv = dotenv.maybeGet('SNAPCHAT_USERNAME')?.trim();
      if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    } catch (_) {
      // dotenv may be uninitialized in tests
    }
    return 'fmd268267';
  }

  static Uri get snapchatAddUri =>
      Uri.parse('https://www.snapchat.com/add/$snapchatUsername');

  static Uri get snapchatDeepLinkUri =>
      Uri.parse('snapchat://add/$snapchatUsername');
}
