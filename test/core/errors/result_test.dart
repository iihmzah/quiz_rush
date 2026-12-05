import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/core/errors/failure.dart';
import 'package:quiz_rush/core/errors/result.dart';

void main() {
  test('Ok pattern-matches in a switch', () {
    final Result<int> r = Ok(3);
    final text = switch (r) {
      Ok(:final value) => 'ok $value',
      Err(:final message) => 'err $message',
    };
    expect(text, 'ok 3');
  });

  test('Err pattern-matches in a switch', () {
    final Result<int> r = Err('boom');
    final text = switch (r) {
      Ok(:final value) => 'ok $value',
      Err(:final message) => 'err $message',
    };
    expect(text, 'err boom');
  });

  test('UserFacingException keeps message', () {
    expect(UserFacingException('hi').message, 'hi');
    expect(UserFacingException('hi').toString(), 'hi');
  });
}
