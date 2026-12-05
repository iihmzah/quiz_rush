import '../../../core/network/api_support.dart';

/// Turns a FirebaseAuthException code into a message safe to show the user.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return "That email address doesn't look right.";
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Wrong email or password.';
    case 'email-already-in-use':
      return 'An account with this email already exists.';
    case 'weak-password':
      return 'Password must be at least 6 characters.';
    case 'network-request-failed':
      return offlineMessage; // same text as the API client uses
    default:
      return 'Sign-in failed. Please try again.';
  }
}
