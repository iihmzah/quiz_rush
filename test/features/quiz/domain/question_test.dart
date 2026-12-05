import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';

Question make() => Question(
      text: 'Q?',
      correctAnswer: 'A',
      incorrectAnswers: ['B', 'C', 'D'],
      answers: ['C', 'A', 'D', 'B'],
      difficulty: Difficulty.easy,
      categoryName: 'General',
    );

void main() {
  test('isCorrect is true only for the correct answer', () {
    final q = make();
    expect(q.isCorrect('A'), isTrue);
    expect(q.isCorrect('B'), isFalse);
    expect(q.isCorrect('a'), isFalse);
  });

  test('answers and incorrectAnswers are unmodifiable', () {
    final q = make();
    expect(() => q.answers.add('X'), throwsUnsupportedError);
    expect(() => q.incorrectAnswers.add('X'), throwsUnsupportedError);
  });

  test('equal questions are == with same hashCode', () {
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
  });
}
