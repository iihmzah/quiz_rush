import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/auth/domain/user_profile.dart';

void main() {
  test('guestName uses the first 4 characters of the uid, upper-case', () {
    expect(UserProfile.guestName('abcd1234'), 'Player-ABCD');
  });
}
