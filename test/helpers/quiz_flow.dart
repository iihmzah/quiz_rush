import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/categories/presentation/categories_providers.dart';

import 'test_app.dart';

const quizTestCategory = Category(9, 'General Knowledge');

/// Fake Open Trivia DB: a token, then 10 questions "Question i?" whose
/// correct answer is always "A" (wrong ones: B, C, D). Text is url3986
/// encoded like the real API. [questionCalls] counts question downloads.
MockClient fakeTriviaClient({List<Uri>? questionCalls}) {
  return MockClient((request) async {
    if (request.url.path.contains('api_token')) {
      return http.Response(jsonEncode({'response_code': 0, 'token': 'T'}), 200);
    }
    questionCalls?.add(request.url);
    return http.Response(
      jsonEncode({
        'response_code': 0,
        'results': List.generate(
          10,
          (i) => {
            'type': 'multiple',
            'difficulty': 'medium',
            'category': Uri.encodeComponent('General Knowledge'),
            'question': Uri.encodeComponent('Question ${i + 1}?'),
            'correct_answer': 'A',
            'incorrect_answers': ['B', 'C', 'D'],
          },
        ),
      }),
      200,
    );
  });
}

/// Real app (AuthGate -> Home as root) with a signed-in guest, one category
/// and the fake trivia server.
Future<Widget> quizFlowApp({
  List<Uri>? questionCalls,
  Map<String, Object> prefsValues = const {},
  List<Override> extraOverrides = const [],
}) async {
  final auth = InMemoryAuthRepository();
  await auth.signInAnonymously();
  return testRoutedApp(
    prefsValues: prefsValues,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      // The default is Firestore; tests use the in-memory fake.
      scoreboardRepositoryProvider.overrideWithValue(
        InMemoryScoreboardRepository(),
      ),
      categoriesProvider.overrideWith((ref) async => [quizTestCategory]),
      httpClientProvider.overrideWithValue(
        fakeTriviaClient(questionCalls: questionCalls),
      ),
      ...extraOverrides,
    ],
  );
}

/// Home -> Play -> pick the category -> Quiz with question 1 on screen.
/// Uses fixed pumps: the timer ring animates for 15 s, so pumpAndSettle
/// would play the whole round.
Future<void> openQuiz(WidgetTester tester) async {
  await tester.pumpAndSettle(); // Home
  await tester.tap(find.text('Play'));
  await tester.pumpAndSettle(); // Categories
  await tester.tap(find.text(quizTestCategory.name));
  await settleQuiz(tester);
}

/// Lets fake HTTP finish and route/switcher animations end (< 1 s, so the
/// countdown does not tick).
Future<void> settleQuiz(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Taps the answer "A" (always correct), waits the 1 s reveal and the
/// slide to the next question.
Future<void> answerCorrectly(WidgetTester tester) async {
  await tester.tap(find.text('A'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(milliseconds: 400));
}
