class AppValidators {
  AppValidators._();

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!regex.hasMatch(v)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? pakistaniPhone(String? value) {
    final cleaned = (value ?? '').trim().replaceAll('-', '');
    final regex = RegExp(r'^03\d{9}$');
    if (!regex.hasMatch(cleaned)) {
      return 'Enter a valid 11-digit number (03XXXXXXXXX).';
    }
    return null;
  }

  static String? transactionId(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 5) {
      return 'Enter a valid Transaction ID (min 5 characters).';
    }
    return null;
  }

  static String? validUrl(String? value) {
    final v = (value ?? '').trim();
    final uri = Uri.tryParse(v);
    if (uri == null ||
        !uri.hasAbsolutePath ||
        (!v.startsWith('http://') && !v.startsWith('https://'))) {
      return 'Enter a valid URL starting with https://';
    }
    return null;
  }
}