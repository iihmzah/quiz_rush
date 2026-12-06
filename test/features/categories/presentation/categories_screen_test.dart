import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/errors/failure.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/categories/presentation/categories_providers.dart';
import 'package:quiz_rush/features/categories/presentation/categories_screen.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_controller.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_state.dart';

import '../../../helpers/test_app.dart';

const _cats = [
  Category(9, 'General Knowledge'),
  Category(17, 'Science: Nature'),
];

void main() {
  testWidgets('shows category names', (tester) async {
    await tester.pumpWidget(
      await testApp(
        const CategoriesScreen(),
        overrides: [categoriesProvider.overrideWith((ref) async => _cats)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('General Knowledge'), findsOneWidget);
    expect(find.text('Science: Nature'), findsOneWidget);
  });

  testWidgets('error shows message and Retry reloads', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      await testApp(
        const CategoriesScreen(),
        overrides: [
          categoriesProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw UserFacingException('Boom message');
            return _cats;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Boom message'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('General Knowledge'), findsOneWidget);
  });

  testWidgets('selecting Hard updates the provider', (tester) async {
    await tester.pumpWidget(
      await testApp(
        const CategoriesScreen(),
        overrides: [categoriesProvider.overrideWith((ref) async => _cats)],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(CategoriesScreen)),
    );
    expect(container.read(selectedDifficultyProvider), Difficulty.hard);
  });

  testWidgets('tapping a category starts the round and opens the quiz', (
    tester,
  ) async {
    final questionUrls = <Uri>[];
    final client = MockClient((request) async {
      if (request.url.path.contains('api_token')) {
        return http.Response(
          jsonEncode({'response_code': 0, 'token': 'T'}),
          200,
        );
      }
      questionUrls.add(request.url);
      return http.Response(
        jsonEncode({
          'response_code': 0,
          'results': List.generate(
            10,
            (i) => {
              'type': 'multiple',
              'difficulty': 'hard',
              'category': 'Science',
              'question': 'Question%20$i%3F',
              'correct_answer': 'A',
              'incorrect_answers': ['B', 'C', 'D'],
            },
          ),
        }),
        200,
      );
    });
    await tester.pumpWidget(
      await testApp(
        const CategoriesScreen(),
        overrides: [
          categoriesProvider.overrideWith((ref) async => _cats),
          httpClientProvider.overrideWithValue(client),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Science: Nature'));
    // Fixed pumps: the quiz timer ring animates for 15 s, so pumpAndSettle
    // would play the whole round.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).last),
    );
    // Quiz route is open AND start() really ran with the picked values.
    expect(find.widgetWithText(AppBar, '1 / 10'), findsOneWidget);
    expect(container.read(quizControllerProvider), isA<QuizInProgress>());
    expect(questionUrls, hasLength(1));
    expect(questionUrls.single.queryParameters['category'], '17');
    expect(questionUrls.single.queryParameters['difficulty'], 'hard');

    // Stop the 1 s countdown timer so none is pending at the end.
    container.read(quizControllerProvider.notifier).quit();
  });
}
