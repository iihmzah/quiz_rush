import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/auth/domain/validators.dart';

void main() {
  group('validateEmail', () {
    test('empty or null', () {
      expect(validateEmail(null), 'Enter your email.');
      expect(validateEmail('  '), 'Enter your email.');
    });
    test('invalid shapes', () {
      const msg = "That email address doesn't look right.";
      expect(validateEmail('abc'), msg);
      expect(validateEmail('abc@def'), msg);
      expect(validateEmail('abc.def@x'), msg);
    });
    test('valid', () {
      expect(validateEmail('a@b.co'), isNull);
      expect(validateEmail(' a@b.co '), isNull);
    });
  });

  group('validatePassword', () {
    test('empty', () => expect(validatePassword(''), 'Enter your password.'));
    test('too short', () {
      expect(
        validatePassword('12345'),
        'Password must be at least 6 characters.',
      );
    });
    test('ok', () => expect(validatePassword('123456'), isNull));
  });

  group('validateDisplayName', () {
    test('empty', () {
      expect(validateDisplayName(' '), 'Enter a display name.');
      expect(validateDisplayName(null), 'Enter a display name.');
    });
    test('ok', () => expect(validateDisplayName('Sam'), isNull));
  });
}
