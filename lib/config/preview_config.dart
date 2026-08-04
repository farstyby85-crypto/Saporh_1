/// Enables a clearly labeled trial/preview build via:
/// `--dart-define=PREVIEW_MODE=true`
class PreviewConfig {
  const PreviewConfig._();

  static const bool isPreview = bool.fromEnvironment(
    'PREVIEW_MODE',
    defaultValue: false,
  );

  static const bannerText = 'نسخة تجريبية للمعاينة — ليست للإنتاج';
}
