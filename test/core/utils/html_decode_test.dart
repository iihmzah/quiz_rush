import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/core/utils/html_decode.dart';

void main() {
  test('decodeTriviaText decodes url3986 text', () {
    expect(decodeTriviaText('What%20is%20%22Pi%22%3F'), 'What is "Pi"?');
  });
}
