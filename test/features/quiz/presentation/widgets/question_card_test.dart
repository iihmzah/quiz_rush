import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/core/widgets/answer_button.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_state.dart';
import 'package:quiz_rush/features/quiz/presentation/widgets/question_card.dart';

import '../../../../helpers/test_app.dart';

AnswerFeedback _feedback({String? selected, int points = 0}) => AnswerFeedback(
  selected: selected,
  correctAnswer: 'Mars',
  isCorrect: selected == 'Mars',
  points: points,
);

final _question = Question(
  text: 'Which planet is red?',
  correctAnswer: 'Mars',
  incorrectAnswers: const ['Venus', 'Jupiter', 'Saturn'],
  answers: const ['Venus', 'Mars', 'Jupiter', 'Saturn'],
  difficulty: Difficulty.easy,
  categoryName: 'Science',
);

void main() {
  group('answerVisualState', () {
    test('no feedback: every answer is idle', () {
      expect(answerVisualState('Mars', null), AnswerVisualState.idle);
      expect(answerVisualState('Venus', null), AnswerVisualState.idle);
    });

    test('wrong choice: chosen red, correct green, rest dimmed', () {
      final f = _feedback(selected: 'Venus');
      expect(answerVisualState('Venus', f), AnswerVisualState.wrong);
      expect(answerVisualState('Mars', f), AnswerVisualState.correct);
      expect(answerVisualState('Saturn', f), AnswerVisualState.dimmed);
    });

    test('right choice: chosen green, rest dimmed', () {
      final f = _feedback(selected: 'Mars', points: 20);
      expect(answerVisualState('Mars', f), AnswerVisualState.correct);
      expect(answerVisualState('Venus', f), AnswerVisualState.dimmed);
    });

    test('timeout: correct green, nothing red', () {
      final f = _feedback();
      expect(answerVisualState('Mars', f), AnswerVisualState.correct);
      expect(answerVisualState('Venus', f), AnswerVisualState.dimmed);
    });
  });

  group('feedbackMessage', () {
    test('correct without streak bonus', () {
      expect(
        feedbackMessage(_feedback(selected: 'Mars', points: 17), streak: 1),
        'Correct! +17 points',
      );
    });

    test('correct with streak bonus mentions x1.5', () {
      expect(
        feedbackMessage(_feedback(selected: 'Mars', points: 25), streak: 3),
        'Correct! +25 points (x1.5 streak)',
      );
    });

    test('wrong and timeout name the right answer', () {
      expect(
        feedbackMessage(_feedback(selected: 'Venus'), streak: 0),
        'Wrong. The answer was Mars',
      );
      expect(
        feedbackMessage(_feedback(), streak: 0),
        'Time is up! The answer was Mars',
      );
    });
  });

  testWidgets('QuestionCard shows the text and calls onAnswer once', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      await testApp(
        Scaffold(
          body: QuestionCard(
            question: _question,
            feedback: null,
            onAnswer: taps.add,
          ),
        ),
      ),
    );

    expect(find.text('Which planet is red?'), findsOneWidget);
    expect(find.byType(AnswerButton), findsNWidgets(4));
    await tester.tap(find.text('Jupiter'));
    expect(taps, ['Jupiter']);
  });

  testWidgets('QuestionCard buttons are not tappable during feedback', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      await testApp(
        Scaffold(
          body: QuestionCard(
            question: _question,
            feedback: _feedback(selected: 'Venus'),
            onAnswer: taps.add,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Jupiter'));
    expect(taps, isEmpty);
  });
}
