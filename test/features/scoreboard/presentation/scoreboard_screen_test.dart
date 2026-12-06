import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/errors/failure.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/categories/presentation/categories_providers.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/features/scoreboard/data/scoreboard_repository.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';
import 'package:quiz_rush/features/scoreboard/domain/score_entry.dart';
import 'package:quiz_rush/features/scoreboard/presentation/scoreboard_screen.dart';

import '../../../helpers/test_app.dart';

ScoreEntry _entry(
  String id,
  String uid,
  String name,
  int score,
  int categoryId,
  String categoryName,
) => ScoreEntry(
  id: id,
  uid: uid,
  displayName: name,
  score: score,
  accuracy: 0.8,
  bestStreak: 3,
  categoryId: categoryId,
  categoryName: categoryName,
  difficulty: Difficulty.hard,
  createdAt: DateTime(2026, 1, 1),
);

const _categories = [Category(9, 'General Knowledge'), Category(17, 'Science')];

Future<Widget> _app({
  bool withScores = true,
  bool categoriesFail = false,
  Completer<List<Category>>? categoriesCompleter,
  ScoreboardRepository? repo,
}) async {
  final scoreboard = repo ?? InMemoryScoreboardRepository();
  if (withScores && scoreboard is InMemoryScoreboardRepository) {
    // Submitted out of order on purpose: the screen must show highest first.
    await scoreboard.submit(
      _entry('a', 'u-ana', 'Ana', 100, 9, 'General Knowledge'),
    );
    await scoreboard.submit(_entry('b', 'u-me', 'Me', 300, 17, 'Science'));
    await scoreboard.submit(
      _entry('c', 'u-leo', 'Leo', 200, 9, 'General Knowledge'),
    );
    await scoreboard.submit(_entry('d', 'u-sam', 'Sam', 50, 17, 'Science'));
  }
  final auth = InMemoryAuthRepository(uidGenerator: () => 'u-me');
  await auth.signInAnonymously();
  return testApp(
    const ScoreboardScreen(),
    overrides: [
      scoreboardRepositoryProvider.overrideWithValue(scoreboard),
      authRepositoryProvider.overrideWithValue(auth),
      categoriesProvider.overrideWith(
        (ref) async => categoriesCompleter != null
            ? categoriesCompleter.future
            : categoriesFail
            ? throw UserFacingException('offline')
            : _categories,
      ),
    ],
  );
}

/// Fails on the first load (Err, or a thrown error when [firstError] is null);
/// later loads succeed, so tapping Retry shows data.
class _FlakyRepository implements ScoreboardRepository {
  _FlakyRepository(this.firstError);
  final Err<List<ScoreEntry>>? firstError;
  int _calls = 0;

  @override
  Future<Result<void>> submit(ScoreEntry entry) async => const Ok(null);

  @override
  Stream<Result<List<ScoreEntry>>> topScores({int? categoryId}) {
    _calls++;
    if (_calls == 1) {
      final err = firstError;
      return err != null
          ? Stream.value(err)
          : Stream.error(StateError('internal detail'));
    }
    return Stream.value(Ok([_entry('b', 'u-me', 'Me', 300, 17, 'Science')]));
  }
}

double _y(WidgetTester t, String text) =>
    t.getTopLeft(find.textContaining(text)).dy;

void main() {
  testWidgets('shows entries highest score first', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    expect(_y(tester, 'Me'), lessThan(_y(tester, 'Leo')));
    expect(_y(tester, 'Leo'), lessThan(_y(tester, 'Ana')));
    expect(_y(tester, 'Ana'), lessThan(_y(tester, 'Sam')));
    expect(find.text('General Knowledge · Hard'), findsNWidgets(2));
  });

  testWidgets('medals for top 3 carry rank semantics, others show number', (
    tester,
  ) async {
    final handle = tester.ensureSemantics(); // semantics are off by default
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    // ListTile merges its children, so the row's label contains "Rank N".
    final tiles = find.byType(ListTile);
    expect(tester.getSemantics(tiles.at(0)).label, contains('Rank 1'));
    expect(tester.getSemantics(tiles.at(2)).label, contains('Rank 3'));
    expect(tester.getSemantics(tiles.at(3)).label, isNot(contains('Rank')));
    expect(find.text('🥇'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('filter shows only the chosen category', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('All categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Science').last);
    await tester.pumpAndSettle();

    expect(find.text('Me (you)'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Leo'), findsNothing);
    expect(find.text('Ana'), findsNothing);
  });

  testWidgets('marks the current user with (you)', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    expect(find.text('Me (you)'), findsOneWidget);
    expect(find.textContaining('(you)'), findsOneWidget);
  });

  testWidgets('empty state', (tester) async {
    await tester.pumpWidget(await _app(withScores: false));
    await tester.pumpAndSettle();

    expect(find.text('No scores yet — be the first!'), findsOneWidget);
  });

  testWidgets('dropdown still works when categories fail to load', (
    tester,
  ) async {
    await tester.pumpWidget(await _app(categoriesFail: true));
    await tester.pumpAndSettle();

    expect(find.text('Me (you)'), findsOneWidget);
    await tester.tap(find.text('All categories'));
    await tester.pumpAndSettle();
    // Closed button + open menu item both show it; nothing else is offered.
    expect(find.text('All categories'), findsNWidgets(2));
    // The button also keeps a copy of the selected item, hence 2 (not 1).
    expect(find.byType(DropdownMenuItem<int?>), findsNWidgets(2));
    expect(find.text('Science'), findsNothing);
  });

  testWidgets('dropdown offers only "All categories" while loading', (
    tester,
  ) async {
    final never = Completer<List<Category>>();
    await tester.pumpWidget(await _app(categoriesCompleter: never));
    await tester.pumpAndSettle();

    expect(find.text('Me (you)'), findsOneWidget);
    await tester.tap(find.text('All categories'));
    await tester.pumpAndSettle();
    // The button also keeps a copy of the selected item, hence 2 (not 1).
    expect(find.byType(DropdownMenuItem<int?>), findsNWidgets(2));
    expect(find.text('Science'), findsNothing);
  });

  testWidgets('shows the repository error message, Retry loads data', (
    tester,
  ) async {
    final repo = _FlakyRepository(Err('Boom message'));
    await tester.pumpWidget(await _app(repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Boom message'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Boom message'), findsNothing);
    expect(find.text('Me (you)'), findsOneWidget);
  });

  testWidgets('unexpected errors show the generic message', (tester) async {
    final repo = _FlakyRepository(null);
    await tester.pumpWidget(await _app(repo: repo));
    await tester.pumpAndSettle();

    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('StateError'), findsNothing);
  });

  testWidgets('reduced motion shows rows immediately', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(await _app());
    await tester.pump();

    final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, 1);
  });
}
