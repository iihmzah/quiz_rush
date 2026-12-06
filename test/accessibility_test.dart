import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/categories/presentation/categories_providers.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';
import 'package:quiz_rush/features/quiz/domain/quiz_round.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_controller.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_state.dart';
import 'package:quiz_rush/features/results/presentation/results_controller.dart';
import 'package:quiz_rush/features/results/presentation/results_screen.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';
import 'package:quiz_rush/features/scoreboard/domain/score_entry.dart';
import 'package:quiz_rush/features/scoreboard/presentation/scoreboard_screen.dart';

import 'helpers/quiz_flow.dart';
import 'helpers/test_app.dart';

/// A finished round (4 correct in a row, then 6 wrong) for the Results screen.
QuizRound _finishedRound() {
  var round = QuizRound.start(
    category: const Category(9, 'General Knowledge'),
    difficulty: Difficulty.easy,
    questions: List.generate(
      10,
      (i) => Question(
        text: 'Q',
        correctAnswer: 'A',
        incorrectAnswers: const ['B', 'C', 'D'],
        answers: const ['A', 'B', 'C', 'D'],
        difficulty: Difficulty.easy,
        categoryName: 'General Knowledge',
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    round = round.recordAnswer(answer: i < 4 ? 'A' : 'B', secondsLeft: 5).round;
    if (!round.isLastQuestion) round = round.advance();
  }
  return round;
}

class _FinishedQuiz extends QuizController {
  @override
  QuizState build() => QuizFinished(_finishedRound());
}

class _FakeResults extends ResultsController {
  @override
  SaveStatus build() => const Saved(isNewBest: true);

  @override
  Future<void> save(QuizRound round) async {}
}

Future<Widget> _scoreboardApp() async {
  final scoreboard = InMemoryScoreboardRepository();
  for (final (id, uid, name, score) in [
    ('a', 'u-ana', 'Ana', 100),
    ('b', 'u-me', 'Me', 300),
  ]) {
    await scoreboard.submit(
      ScoreEntry(
        id: id,
        uid: uid,
        displayName: name,
        score: score,
        accuracy: 0.8,
        bestStreak: 3,
        categoryId: 9,
        categoryName: 'General Knowledge',
        difficulty: Difficulty.hard,
        createdAt: DateTime(2026, 1, 1),
      ),
    );
  }
  final auth = InMemoryAuthRepository(uidGenerator: () => 'u-me');
  await auth.signInAnonymously();
  return testApp(
    const ScoreboardScreen(),
    overrides: [
      scoreboardRepositoryProvider.overrideWithValue(scoreboard),
      authRepositoryProvider.overrideWithValue(auth),
      categoriesProvider.overrideWith(
        (ref) async => [const Category(9, 'General Knowledge')],
      ),
    ],
  );
}

/// Checks the three guidelines on whatever is currently on screen.
Future<void> _expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void _quit(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator)))
        .read(quizControllerProvider.notifier)
        .quit();

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    group('accessibility (${brightness.name})', () {
      late SemanticsHandle handle;

      Future<void> start(WidgetTester tester, Widget app) async {
        handle = tester.ensureSemantics();
        // The app uses ThemeMode.system, so this picks the theme.
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await tester.pumpWidget(app);
        // Guard: make sure the theme we think we are testing is the one used.
        expect(
          Theme.of(tester.element(find.byType(Navigator))).brightness,
          brightness,
        );
      }

      testWidgets('Login', (tester) async {
        await start(
          tester,
          await testRoutedApp(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                InMemoryAuthRepository(),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await _expectAccessible(tester);
        handle.dispose();
      });

      testWidgets('Home', (tester) async {
        await start(tester, await quizFlowApp());
        await tester.pumpAndSettle();
        await _expectAccessible(tester);
        handle.dispose();
      });

      testWidgets('Categories', (tester) async {
        await start(tester, await quizFlowApp());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await _expectAccessible(tester);
        handle.dispose();
      });

      testWidgets('Quiz in progress and after a wrong answer', (tester) async {
        await start(tester, await quizFlowApp());
        await openQuiz(tester);
        await _expectAccessible(tester);

        // Wrong answer: shows both the red and the green answer colours.
        await tester.tap(find.text('B'));
        await tester.pump();
        await _expectAccessible(tester);
        _quit(tester);
        handle.dispose();
      });

      testWidgets('Quiz with a streak chip', (tester) async {
        await start(tester, await quizFlowApp());
        await openQuiz(tester);
        for (var i = 0; i < 3; i++) {
          await answerCorrectly(tester);
        }
        expect(find.textContaining('\u{1F525}'), findsOneWidget);
        await _expectAccessible(tester);
        _quit(tester);
        handle.dispose();
      });

      testWidgets('Results', (tester) async {
        await start(
          tester,
          await testApp(
            const ResultsScreen(),
            overrides: [
              quizControllerProvider.overrideWith(_FinishedQuiz.new),
              resultsControllerProvider.overrideWith(_FakeResults.new),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await _expectAccessible(tester);
        handle.dispose();
      });

      testWidgets('Scoreboard', (tester) async {
        await start(tester, await _scoreboardApp());
        await tester.pumpAndSettle();
        await _expectAccessible(tester);
        handle.dispose();
      });
    });
  }
}
