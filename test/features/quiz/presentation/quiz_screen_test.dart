import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_controller.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_screen.dart';
import 'package:quiz_rush/features/quiz/domain/quiz_round.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_state.dart';
import 'package:quiz_rush/features/results/presentation/results_controller.dart';
import 'package:quiz_rush/features/results/presentation/results_screen.dart';

import '../../../helpers/quiz_flow.dart';
import '../../../helpers/test_app.dart';

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator)));

/// Stops the countdown so no timer is pending when the test ends.
void _quit(WidgetTester tester) =>
    _container(tester).read(quizControllerProvider.notifier).quit();

void main() {
  testWidgets('shows question 1 text and "1 / 10"', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    expect(find.text('Question 1?'), findsOneWidget);
    expect(find.text('1 / 10'), findsOneWidget);
    expect(find.text('Score 0'), findsOneWidget);
    for (final answer in ['A', 'B', 'C', 'D']) {
      expect(find.text(answer), findsOneWidget);
    }
    _quit(tester);
  });

  testWidgets('tap correct: button says correct, score 25, feedback line', (
    tester,
  ) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    await tester.tap(find.text('A'));
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp(r': A, correct$')), findsOneWidget);
    expect(find.text('Score 25'), findsOneWidget);
    expect(find.text('Correct! +25 points'), findsOneWidget);
    _quit(tester);
  });

  testWidgets('after the 1 s reveal question 2 slides in', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    await answerCorrectly(tester);

    expect(find.text('Question 2?'), findsOneWidget);
    expect(find.text('Question 1?'), findsNothing);
    expect(find.text('2 / 10'), findsOneWidget);
    _quit(tester);
  });

  testWidgets('wrong tap: red button, correct one green, feedback text', (
    tester,
  ) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    await tester.tap(find.text('B'));
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp(r': B, wrong$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r': A, correct$')), findsOneWidget);
    expect(find.text('Wrong. The answer was A'), findsOneWidget);
    expect(find.text('Score 0'), findsOneWidget);
    _quit(tester);
  });

  testWidgets('tapping during the reveal is ignored', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    await tester.tap(find.text('A'));
    await tester.pump();
    // Second (and third) tap while the answer is being shown.
    await tester.tap(find.text('B'));
    await tester.tap(find.text('A'));
    await tester.pump();

    expect(find.text('Score 25'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r': B, wrong$')), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    // Exactly one step forward, not two.
    expect(find.text('2 / 10'), findsOneWidget);
    expect(find.text('Score 25'), findsOneWidget);
    _quit(tester);
  });

  testWidgets('after 15 s the timeout reveals the correct answer', (
    tester,
  ) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.text('Time is up! The answer was A'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r': A, correct$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r', wrong$')), findsNothing);
    expect(find.text('Score 0'), findsOneWidget);
    _quit(tester);
  });

  testWidgets('finishing 10 questions opens Results with score, 100%, '
      'New best!', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    for (var i = 0; i < 10; i++) {
      await answerCorrectly(tester);
    }
    await tester.pumpAndSettle();

    // 25 + 25 + 8 x 37 (streak bonus from the 3rd answer) = 346.
    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(
      find.byType(QuizScreen, skipOffstage: false),
      findsNothing,
    ); // replaced, not pushed
    expect(find.text('346'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('10'), findsOneWidget); // best streak
    expect(find.text('New best!'), findsOneWidget);
  });

  testWidgets('Play again goes back to the Quiz with "Score 0"', (
    tester,
  ) async {
    final calls = <Uri>[];
    await tester.pumpWidget(await quizFlowApp(questionCalls: calls));
    await openQuiz(tester);
    for (var i = 0; i < 10; i++) {
      await answerCorrectly(tester);
    }
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play again'));
    await settleQuiz(tester);

    expect(find.byType(QuizScreen), findsOneWidget);
    expect(find.byType(ResultsScreen, skipOffstage: false), findsNothing);
    expect(find.text('Score 0'), findsOneWidget);
    expect(find.text('1 / 10'), findsOneWidget);
    // Same category + difficulty as the first round.
    expect(calls, hasLength(2));
    expect(calls.last.queryParameters['category'], '9');
    expect(calls.last.queryParameters['difficulty'], 'medium');
    _quit(tester);
  });

  testWidgets('a finished round is saved exactly once', (tester) async {
    final saved = <QuizRound>[];
    await tester.pumpWidget(
      await quizFlowApp(
        extraOverrides: [
          resultsControllerProvider.overrideWith(() => _SpyResults(saved)),
        ],
      ),
    );
    await openQuiz(tester);
    for (var i = 0; i < 10; i++) {
      await answerCorrectly(tester);
    }
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    expect(saved.single.score, 346);
  });

  testWidgets('round ending while the quit dialog is open still opens '
      'Results (and closes the dialog)', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);
    for (var i = 0; i < 9; i++) {
      await answerCorrectly(tester);
    }
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    expect(find.text('Quit this round?'), findsOneWidget);

    // Question 10 times out (15 s) and its reveal ends (1 s).
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();

    expect(find.text('Quit this round?'), findsNothing);
    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(find.byType(QuizScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('Home on Results returns to the Home screen', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);
    for (var i = 0; i < 10; i++) {
      await answerCorrectly(tester);
    }
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Your best score'), findsOneWidget);
    expect(find.text('346'), findsOneWidget); // Home shows the new best
  });

  testWidgets('back button asks "Quit this round?"; Stay keeps playing, '
      'Quit stops the round', (tester) async {
    await tester.pumpWidget(await quizFlowApp());
    await openQuiz(tester);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Quit this round?'), findsOneWidget);

    await tester.tap(find.text('Stay'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Quit this round?'), findsNothing);
    expect(find.byType(QuizScreen), findsOneWidget);
    expect(
      _container(tester).read(quizControllerProvider),
      isA<QuizInProgress>(),
    );

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Quit'));
    await tester.pumpAndSettle();

    expect(find.byType(QuizScreen, skipOffstage: false), findsNothing);
    expect(find.text('Choose a category'), findsOneWidget);
    expect(_container(tester).read(quizControllerProvider), isA<QuizIdle>());
  });

  testWidgets('loading shows "Getting questions…"', (tester) async {
    await tester.pumpWidget(await testApp(const QuizScreen()));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuizScreen)),
    );
    // QuizIdle (screen opened without a round) shows the same loading view.
    expect(find.text('Getting questions…'), findsOneWidget);
    // Explains the wait (rate limit: one request per 5 s, up to 3 requests).
    expect(
      find.text(
        'The quiz server allows one request every 5 seconds, '
        'so this can take up to 15 seconds.',
      ),
      findsOneWidget,
    );
    expect(container.read(quizControllerProvider), isA<QuizIdle>());
  });

  testWidgets('error shows the message and Retry', (tester) async {
    await tester.pumpWidget(
      await testApp(
        const QuizScreen(),
        overrides: [
          quizControllerProvider.overrideWith(
            () => _ErrorQuiz('No internet connection.'),
          ),
        ],
      ),
    );

    expect(find.text('No internet connection.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('Getting questions…'), findsOneWidget);
  });
}

class _ErrorQuiz extends QuizController {
  _ErrorQuiz(this.message);
  final String message;

  @override
  QuizState build() => QuizError(message);

  @override
  void retry() => state = const QuizLoading();
}

/// Real ResultsController that also records every save() call.
class _SpyResults extends ResultsController {
  _SpyResults(this.calls);
  final List<QuizRound> calls;

  @override
  Future<void> save(QuizRound round) {
    calls.add(round);
    return super.save(round);
  }
}
