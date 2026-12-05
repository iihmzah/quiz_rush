import '../../categories/domain/category.dart';
import 'difficulty.dart';
import 'question.dart';
import 'scoring.dart';

/// Immutable state of one quiz round. Every change returns a new object.
class QuizRound {
  QuizRound._({
    required this.category,
    required this.difficulty,
    required List<Question> questions,
    required this.currentIndex,
    required this.score,
    required this.streak,
    required this.bestStreak,
    required this.correctCount,
  }) : questions = List.unmodifiable(questions);

  /// Starts a fresh round at question 0 with all counters at 0.
  factory QuizRound.start({
    required Category category,
    required Difficulty difficulty,
    required List<Question> questions,
  }) {
    assert(questions.isNotEmpty, 'A round needs at least one question');
    return QuizRound._(
      category: category,
      difficulty: difficulty,
      questions: questions,
      currentIndex: 0,
      score: 0,
      streak: 0,
      bestStreak: 0,
      correctCount: 0,
    );
  }

  final Category category;
  final Difficulty difficulty;
  final List<Question> questions;
  final int currentIndex;
  final int score;
  final int streak;
  final int bestStreak;
  final int correctCount;

  Question get currentQuestion => questions[currentIndex];
  bool get isLastQuestion => currentIndex == questions.length - 1;
  double get accuracy => correctCount / questions.length;

  QuizRound copyWith({
    int? currentIndex,
    int? score,
    int? streak,
    int? bestStreak,
    int? correctCount,
  }) =>
      QuizRound._(
        category: category,
        difficulty: difficulty,
        questions: questions,
        currentIndex: currentIndex ?? this.currentIndex,
        score: score ?? this.score,
        streak: streak ?? this.streak,
        bestStreak: bestStreak ?? this.bestStreak,
        correctCount: correctCount ?? this.correctCount,
      );

  /// Scores an answer without moving on; call [advance] afterwards.
  /// `answer == null` means the timer ran out (counts as wrong).
  ({QuizRound round, int points, bool correct}) recordAnswer({
    required String? answer,
    required int secondsLeft,
  }) {
    final correct = answer != null && currentQuestion.isCorrect(answer);
    final newStreak = correct ? streak + 1 : 0;
    final points = pointsFor(
      correct: correct,
      secondsLeft: secondsLeft,
      newStreak: newStreak,
    );
    final updated = copyWith(
      score: score + points,
      streak: newStreak,
      bestStreak: newStreak > bestStreak ? newStreak : bestStreak,
      correctCount: correct ? correctCount + 1 : correctCount,
    );
    return (round: updated, points: points, correct: correct);
  }

  /// Moves to the next question.
  QuizRound advance() => copyWith(currentIndex: currentIndex + 1);
}
