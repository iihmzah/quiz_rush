// Pure form validators: return an error message, or null when the value is OK.

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email.';
  final at = email.indexOf('@');
  // Needs an '@' and a '.' somewhere after it (a simple, forgiving check).
  if (at < 1 || !email.substring(at + 1).contains('.')) {
    return "That email address doesn't look right.";
  }
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Enter your password.';
  if (password.length < 6) return 'Password must be at least 6 characters.';
  return null;
}

String? validateDisplayName(String? value) {
  if ((value ?? '').trim().isEmpty) return 'Enter a display name.';
  return null;
}
