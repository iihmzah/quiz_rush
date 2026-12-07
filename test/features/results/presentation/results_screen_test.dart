import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/widgets/error_retry_view.dart';
import 'package:quiz_rush/core/widgets/score_chip.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';
import 'package:quiz_rush/features/quiz/domain/quiz_round.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_controller.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_state.dart';
import 'package:quiz_rush/features/results/presentation/results_controller.dart';
import 'package:quiz_rush/features/results/presentation/results_screen.dart';
import 'package:quiz_rush/features/results/presentation/widgets/confetti.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';

import '../../../helpers/test_app.dart';

/// A finished 10-question round with [correct] right answers (answered with
/// 5 s left, so 15 points each before the streak bonus).
QuizRound _round({required int correct}) {
  var round = QuizRound.start(
    category: const Category(9, 'General Knowledge'),
    difficulty: Difficulty.easy,
    questions: List.generate(
      10,
      (i) => Question(
        text: 'Q$i',
        correctAnswer: 'A',
        incorrectAnswers: const ['B', 'C', 'D'],
        answers: const ['A', 'B', 'C', 'D'],
        difficulty: Difficulty.easy,
        categoryName: 'General Knowledge',
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    round = round
        .recordAnswer(answer: i < correct ? 'A' : 'B', secondsLeft: 5)
        .round;
    if (!round.isLastQuestion) round = round.advance();
  }
  return round;
}

class _FinishedQuiz extends QuizController {
  _FinishedQuiz(this.round);
  final QuizRound round;

  @override
  QuizState build() => QuizFinished(round);
}

class _FakeResults extends ResultsController {
  _FakeResults(this.status);
  final SaveStatus status;

  @override
  SaveStatus build() => status;

  @override
  Future<void> save(QuizRound round) async {}
}

Future<Widget> _app(QuizRound round, SaveStatus status) => testApp(
  const ResultsScreen(),
  overrides: [
    quizControllerProvider.overrideWith(() => _FinishedQuiz(round)),
    resultsControllerProvider.overrideWith(() => _FakeResults(status)),
    // The Scoreboard button opens a screen that reads both repositories.
    authRepositoryProvider.overrideWithValue(InMemoryAuthRepository()),
    scoreboardRepositoryProvider.overrideWithValue(
      InMemoryScoreboardRepository(),
    ),
  ],
);

void main() {
  testWidgets('score counts up to the final value; accuracy and streak', (
    tester,
  ) async {
    final round = _round(correct: 4); // 15 + 15 + 22 + 22 = 74, streak 4
    await tester.pumpWidget(await _app(round, const Saved(isNewBest: false)));

    await tester.pump(const Duration(milliseconds: 600));
    // Half-way through the 1200 ms count-up the big number is not final yet.
    expect(find.text('74'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('74'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byType(ScoreChip), findsOneWidget); // Hero target
    expect(find.text('New best!'), findsNothing);
    // Accuracy < 70 % and no new best: no confetti.
    expect(find.byType(Confetti), findsNothing);
  });

  testWidgets('"New best!" badge and confetti for a new best', (tester) async {
    await tester.pumpWidget(
      await _app(_round(correct: 2), const Saved(isNewBest: true)),
    );
    await tester.pump();

    expect(find.text('New best!'), findsOneWidget);
    expect(find.byType(Confetti), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('confetti for accuracy >= 70% even without a new best', (
    tester,
  ) async {
    await tester.pumpWidget(
      await _app(_round(correct: 7), const Saved(isNewBest: false)),
    );
    await tester.pump();

    expect(find.byType(Confetti), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: no confetti, score shown at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final round = _round(correct: 10);
    await tester.pumpWidget(await _app(round, const Saved(isNewBest: true)));
    await tester.pump();

    expect(find.text('${round.score}'), findsOneWidget);
    expect(find.byType(Confetti), findsNothing);
    expect(find.text('New best!'), findsOneWidget);
  });

  testWidgets('scoreboard warning is shown', (tester) async {
    await tester.pumpWidget(
      await _app(
        _round(correct: 1),
        const Saved(isNewBest: false, warning: 'Score not saved online.'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Score not saved online.'), findsOneWidget);
  });

  testWidgets('while saving a "Saving" hint is shown', (tester) async {
    await tester.pumpWidget(await _app(_round(correct: 1), const Saving()));
    await tester.pump();

    expect(find.text('Saving your score…'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('Scoreboard button opens the scoreboard', (tester) async {
    await tester.pumpWidget(
      await _app(_round(correct: 1), const Saved(isNewBest: false)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scoreboard'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Scoreboard'), findsOneWidget);
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('No scores yet — be the first!'), findsOneWidget);
  });
}
