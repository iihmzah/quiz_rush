import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/domain/scoring.dart';

void main() {
  test('correct answer gives 10 + seconds left', () {
    expect(pointsFor(correct: true, secondsLeft: 7, newStreak: 1), 17);
  });

  test('streak of 3 applies x1.5 and truncates', () {
    expect(pointsFor(correct: true, secondsLeft: 7, newStreak: 3), 25);
    expect(pointsFor(correct: true, secondsLeft: 0, newStreak: 3), 15);
  });

  test('wrong answer gives 0 even on a streak', () {
    expect(pointsFor(correct: false, secondsLeft: 10, newStreak: 0), 0);
    expect(pointsFor(correct: false, secondsLeft: 10, newStreak: 5), 0);
  });
}
