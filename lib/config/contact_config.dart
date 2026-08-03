import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public contact channels for صبورا.
class ContactConfig {
  const ContactConfig._();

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
    return 'sabora.app';
  }

  static Uri get snapchatAddUri =>
      Uri.parse('https://www.snapchat.com/add/$snapchatUsername');

  static Uri get snapchatDeepLinkUri =>
      Uri.parse('snapchat://add/$snapchatUsername');
}
