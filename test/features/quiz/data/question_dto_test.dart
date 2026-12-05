import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/data/question_dto.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';

Map<String, dynamic> _json() => {
  'type': 'multiple',
  'difficulty': 'easy',
  'category': 'General%20Knowledge',
  'question': 'What%20is%20%22Pi%22%3F',
  'correct_answer': '3.14',
  'incorrect_answers': ['3', '4', 'Caf%C3%A9'],
};

void main() {
  test('decodes every string and keeps all four answers', () {
    final q = questionFromJson(_json(), Random(1));
    expect(q.text, 'What is "Pi"?');
    expect(q.categoryName, 'General Knowledge');
    expect(q.difficulty, Difficulty.easy);
    expect(q.correctAnswer, '3.14');
    expect(q.incorrectAnswers, ['3', '4', 'Café']);
    expect(q.answers, hasLength(4));
    expect(q.answers, containsAll(['3.14', '3', '4', 'Café']));
  });

  test('shuffle is deterministic for a seeded Random', () {
    final a = questionFromJson(_json(), Random(1));
    final b = questionFromJson(_json(), Random(1));
    expect(a.answers, b.answers);
  });

  test(
    'malformed percent-encoding throws (FormatException or ArgumentError)',
    () {
      // '%ZZ' -> FormatException; truncated '100%' -> ArgumentError.
      for (final text in ['%ZZ', '100%']) {
        final bad = _json()..['question'] = text;
        expect(() => questionFromJson(bad, Random(1)), throwsA(anything));
      }
    },
  );
}
