import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quiz_rush/app/app.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';

import 'helpers/quiz_flow.dart';
import 'helpers/test_app.dart';

/// Fake Open Trivia DB that also serves the category list.
MockClient _fakeOpenTrivia() {
  final trivia = fakeTriviaClient();
  return MockClient((request) async {
    if (request.url.path.contains('api_category')) {
      return http.Response(
        jsonEncode({
          'trivia_categories': [
            {'id': 9, 'name': 'General Knowledge'},
          ],
        }),
        200,
      );
    }
    return trivia.get(request.url);
  });
}

void main() {
  testWidgets('guest plays a full round and sees the score on the scoreboard', (
    tester,
  ) async {
    // The real QuizRushApp; the network, auth and scoreboard are faked so the
    // test never touches Firebase.
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: await baseOverrides([
          httpClientProvider.overrideWithValue(_fakeOpenTrivia()),
          authRepositoryProvider.overrideWithValue(InMemoryAuthRepository()),
          scoreboardRepositoryProvider.overrideWithValue(
            InMemoryScoreboardRepository(),
          ),
        ]),
        child: const QuizRushApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play as guest'));
    await tester.pumpAndSettle(); // Home
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle(); // Categories
    await tester.tap(find.text('General Knowledge'));
    await settleQuiz(tester);
    expect(find.text('1 / 10'), findsOneWidget);

    for (var i = 0; i < 10; i++) {
      await answerCorrectly(tester);
    }
    await tester.pumpAndSettle(); // Results

    // 25 + 25 + 8 x 37 (streak bonus from the 3rd answer) = 346.
    expect(find.text('346'), findsOneWidget);

    await tester.tap(find.text('Scoreboard'));
    await tester.pumpAndSettle();

    expect(find.textContaining('(you)'), findsOneWidget);
    expect(find.text('346'), findsOneWidget);
  });
}
