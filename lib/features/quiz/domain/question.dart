import 'difficulty.dart';

/// One multiple-choice question. [answers] is already shuffled (once, at creation).
class Question {
  // List.unmodifiable stops anyone from changing the lists later,
  // which is why this constructor cannot be const.
  Question({
    required this.text,
    required this.correctAnswer,
    required List<String> incorrectAnswers,
    required List<String> answers,
    required this.difficulty,
    required this.categoryName,
  })  : incorrectAnswers = List.unmodifiable(incorrectAnswers),
        answers = List.unmodifiable(answers);

  final String text;
  final String correctAnswer;
  final List<String> incorrectAnswers;
  final List<String> answers;
  final Difficulty difficulty;
  final String categoryName;

  bool isCorrect(String answer) => answer == correctAnswer;

  @override
  bool operator ==(Object other) =>
      other is Question &&
      other.text == text &&
      other.correctAnswer == correctAnswer &&
      _listEquals(other.incorrectAnswers, incorrectAnswers) &&
      _listEquals(other.answers, answers) &&
      other.difficulty == difficulty &&
      other.categoryName == categoryName;

  @override
  int get hashCode => Object.hash(
        text,
        correctAnswer,
        Object.hashAll(incorrectAnswers),
        Object.hashAll(answers),
        difficulty,
        categoryName,
      );
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
