import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/widgets/app_logo.dart';
import 'package:quiz_rush/core/widgets/error_retry_view.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/categories/presentation/categories_providers.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';

import '../../../helpers/test_app.dart';

Future<Widget> _signedInApp([Map<String, Object> prefs = const {}]) async {
  final repo = InMemoryAuthRepository();
  await repo.signInAnonymously();
  return testRoutedApp(
    prefsValues: prefs,
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      // Default is Firestore; the Scoreboard button needs a fake.
      scoreboardRepositoryProvider.overrideWithValue(
        InMemoryScoreboardRepository(),
      ),
      // Keep the Play test off the network.
      categoriesProvider.overrideWith((ref) async => []),
    ],
  );
}

void main() {
  testWidgets('shows greeting and "--" before any round', (tester) async {
    await tester.pumpWidget(await _signedInApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('Hi, Player-'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
  });

  testWidgets('shows the saved overall best score', (tester) async {
    await tester.pumpWidget(await _signedInApp({'best_overall': 120}));
    await tester.pumpAndSettle();

    expect(find.text('120'), findsOneWidget);
    expect(find.text('--'), findsNothing);
  });

  testWidgets('sign out returns to Login', (tester) async {
    await tester.pumpWidget(await _signedInApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Play as guest'), findsOneWidget);
  });

  testWidgets('Scoreboard button opens the scoreboard screen', (tester) async {
    await tester.pumpWidget(await _signedInApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scoreboard'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Scoreboard'), findsOneWidget);
    // The normal empty state, not the error view.
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('No scores yet — be the first!'), findsOneWidget);
  });

  testWidgets('Play button opens categories', (tester) async {
    await tester.pumpWidget(await _signedInApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a category'), findsOneWidget);
  });

  testWidgets('logo flies from Home to Categories (Hero)', (tester) async {
    await tester.pumpWidget(await _signedInApp());
    await tester.pumpAndSettle();
    final logoText = find.text('QuizRush');
    final homeHeight = tester.getRect(logoText).height;

    await tester.tap(find.text('Play'));
    await tester.pump(); // the flight starts
    await tester.pump(const Duration(milliseconds: 150)); // mid-flight
    // getRect includes the FittedBox scaling, so it shows the in-between size.
    final midHeight = tester.getRect(logoText).height;

    await tester.pumpAndSettle();
    expect(find.byType(AppLogo), findsOneWidget); // only the Categories logo
    final categoriesHeight = tester.getRect(logoText).height;

    expect(categoriesHeight, lessThan(homeHeight));
    expect(midHeight, lessThan(homeHeight));
    expect(midHeight, greaterThan(categoriesHeight));
  });
}
