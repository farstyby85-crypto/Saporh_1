/// Clear Arabic validation messages for user-facing forms.
abstract final class AppValidators {
  static final _emailRegex = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
  );

  static String? requiredText(String? value, {String field = 'هذا الحقل'}) {
    if (value == null || value.trim().isEmpty) {
      return 'يرجى إدخال $field';
    }
    return null;
  }

  static String? minLength(
    String? value, {
    required int min,
    String field = 'النص',
  }) {
    final required = requiredText(value, field: field);
    if (required != null) return required;
    if (value!.trim().length < min) {
      return 'يرجى إدخال $field بحد أدنى $min أحرف';
    }
    return null;
  }

  static String? email(String? value) {
    final required = requiredText(value, field: 'البريد الإلكتروني');
    if (required != null) return required;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'يرجى إدخال بريد إلكتروني صالح';
    }
    return null;
  }

  static String? password(String? value) {
    final required = requiredText(value, field: 'كلمة المرور');
    if (required != null) return required;
    if (value!.trim().length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
    }
    return null;
  }

  static String? discussionTitle(String? value) {
    return minLength(value, min: 5, field: 'عنوان السؤال');
  }

  static String? discussionBody(String? value) {
    return minLength(value, min: 10, field: 'تفاصيل السؤال');
  }

  static String? replyBody(String? value) {
    return minLength(value, min: 2, field: 'نص الرد');
  }
}
