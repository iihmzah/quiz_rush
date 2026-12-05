import 'dart:math';

import '../../../core/utils/html_decode.dart';
import '../domain/difficulty.dart';
import '../domain/question.dart';

/// Builds a [Question] from one `results` item (requested with encode=url3986,
/// so every string is percent-encoded). Throws FormatException if decoding fails.
Question questionFromJson(Map<String, dynamic> json, Random random) {
  final correct = decodeTriviaText(json['correct_answer'] as String);
  final incorrect = (json['incorrect_answers'] as List)
      .map((e) => decodeTriviaText(e as String))
      .toList();
  // Shuffle once here; the Question keeps this order forever.
  final answers = List.of([correct, ...incorrect])..shuffle(random);
  final difficultyName = decodeTriviaText(json['difficulty'] as String);
  return Question(
    text: decodeTriviaText(json['question'] as String),
    correctAnswer: correct,
    incorrectAnswers: incorrect,
    answers: answers,
    difficulty: Difficulty.values.byName(difficultyName),
    categoryName: decodeTriviaText(json['category'] as String),
  );
}
