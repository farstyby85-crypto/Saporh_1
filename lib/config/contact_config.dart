import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public contact channels and store-required legal URLs for سبوره / Saporh.
class ContactConfig {
  const ContactConfig._();

  /// Display name shown on Snapchat.
  static const displayName = 'Saporh';

  /// Snapcode image asset (scan to add).
  static const snapcodeAsset = 'assets/branding/snapcode_fmd268267.png';

  /// Yellow share-style card with snapcode + username.
  static const snapchatCardAsset = 'assets/branding/snapchat_card.png';

  /// Public Privacy Policy URL (required by Apple App Store & Google Play).
  /// Override with `--dart-define=PRIVACY_POLICY_URL=...` or `.env`.
  static String get privacyPolicyUrl {
    const fromDefine = String.fromEnvironment('PRIVACY_POLICY_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    try {
      final fromEnv = dotenv.maybeGet('PRIVACY_POLICY_URL')?.trim();
      if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    } catch (_) {}
    return defaultPrivacyPolicyUrl;
  }

  /// Public Terms of Service URL.
  static String get termsOfServiceUrl {
    const fromDefine = String.fromEnvironment('TERMS_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    try {
      final fromEnv = dotenv.maybeGet('TERMS_URL')?.trim();
      if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    } catch (_) {}
    return defaultTermsUrl;
  }

  /// Canonical production URLs for App Store / Play Console.
  static const githubPagesPrivacyUrl =
      'https://farstyby85-crypto.github.io/Saporh_1/privacy/';
  static const githubPagesTermsUrl =
      'https://farstyby85-crypto.github.io/Saporh_1/terms/';

  /// Defaults prefer GitHub Pages; override via dart-define/.env if needed.
  static const defaultPrivacyPolicyUrl = githubPagesPrivacyUrl;
  static const defaultTermsUrl = githubPagesTermsUrl;

  /// Temporary CDN mirror (feature branch) — use only via dart-define if Pages is down.
  static const fallbackPrivacyPolicyUrl =
      'https://rawcdn.githack.com/farstyby85-crypto/Saporh_1/cursor/sabora-database-4f0b/docs/privacy/index.html';
  static const fallbackTermsUrl =
      'https://rawcdn.githack.com/farstyby85-crypto/Saporh_1/cursor/sabora-database-4f0b/docs/terms/index.html';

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

  static Uri get privacyPolicyUri => Uri.parse(privacyPolicyUrl);
  static Uri get termsOfServiceUri => Uri.parse(termsOfServiceUrl);

  static Uri get snapchatAddUri =>
      Uri.parse('https://www.snapchat.com/add/$snapchatUsername');

  static Uri get snapchatDeepLinkUri =>
      Uri.parse('snapchat://add/$snapchatUsername');
}
