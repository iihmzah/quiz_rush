import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';
import 'package:quiz_rush/features/quiz/domain/quiz_round.dart';

Question q(int i) => Question(
      text: 'Q$i?',
      correctAnswer: 'A',
      incorrectAnswers: ['B', 'C', 'D'],
      answers: ['B', 'A', 'C', 'D'],
      difficulty: Difficulty.easy,
      categoryName: 'General',
    );

QuizRound startRound(int n) => QuizRound.start(
      category: const Category(9, 'General'),
      difficulty: Difficulty.easy,
      questions: List.generate(n, q),
    );

void main() {
  test('start begins with zeroed counters', () {
    final r = startRound(4);
    expect(r.currentIndex, 0);
    expect(r.score, 0);
    expect(r.streak, 0);
    expect(r.bestStreak, 0);
    expect(r.correctCount, 0);
    expect(r.currentQuestion, q(0));
  });

  test('start asserts questions are not empty', () {
    expect(() => startRound(0), throwsAssertionError);
  });

  test('questions list is unmodifiable', () {
    expect(() => startRound(2).questions.add(q(9)), throwsUnsupportedError);
  });

  test('three correct answers then a timeout', () {
    var r = startRound(4);
    final expected = [20, 20, 30];
    var total = 0;
    for (var i = 0; i < 3; i++) {
      final res = r.recordAnswer(answer: 'A', secondsLeft: 10);
      expect(res.correct, isTrue);
      expect(res.points, expected[i]);
      total += expected[i];
      expect(res.round.score, total);
      r = res.round.advance();
    }
    expect(r.streak, 3);
    expect(r.bestStreak, 3);

    final timeout = r.recordAnswer(answer: null, secondsLeft: 0);
    expect(timeout.correct, isFalse);
    expect(timeout.points, 0);
    expect(timeout.round.streak, 0);
    expect(timeout.round.bestStreak, 3);
    expect(timeout.round.score, total);
    expect(timeout.round.accuracy, 0.75);
  });

  test('wrong answer resets streak', () {
    final res = startRound(2).recordAnswer(answer: 'B', secondsLeft: 5);
    expect(res.correct, isFalse);
    expect(res.round.correctCount, 0);
    expect(res.round.streak, 0);
  });

  test('recordAnswer does not advance; advance increments index', () {
    final res = startRound(3).recordAnswer(answer: 'A', secondsLeft: 1);
    expect(res.round.currentIndex, 0);
    expect(res.round.advance().currentIndex, 1);
  });

  test('isLastQuestion is true on the final index', () {
    var r = startRound(10);
    for (var i = 0; i < 9; i++) {
      expect(r.isLastQuestion, isFalse);
      r = r.advance();
    }
    expect(r.currentIndex, 9);
    expect(r.isLastQuestion, isTrue);
  });
}
