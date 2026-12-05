import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';

void main() {
  test('name is the API value and label is capitalised', () {
    expect(Difficulty.medium.name, 'medium');
    expect(Difficulty.medium.label, 'Medium');
    expect(Difficulty.easy.label, 'Easy');
    expect(Difficulty.hard.label, 'Hard');
  });
}
