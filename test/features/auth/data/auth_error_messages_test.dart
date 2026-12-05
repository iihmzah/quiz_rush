import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/auth/data/auth_error_messages.dart';

void main() {
  test('maps every known code to its message', () {
    expect(
      authErrorMessage('invalid-email'),
      "That email address doesn't look right.",
    );
    for (final code in [
      'user-not-found',
      'wrong-password',
      'invalid-credential',
    ]) {
      expect(authErrorMessage(code), 'Wrong email or password.');
    }
    expect(
      authErrorMessage('email-already-in-use'),
      'An account with this email already exists.',
    );
    expect(
      authErrorMessage('weak-password'),
      'Password must be at least 6 characters.',
    );
    expect(
      authErrorMessage('network-request-failed'),
      'No internet connection. Check your connection and try again.',
    );
    expect(
      authErrorMessage('something-else'),
      'Sign-in failed. Please try again.',
    );
  });
}
