/// Exception whose [message] can be shown to the user as-is.
/// Providers throw it so `AsyncError.error` carries the text.
class UserFacingException implements Exception {
  UserFacingException(this.message);
  final String message;

  @override
  String toString() => message;
}
