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

  testWidgets('tapping a category starts the quiz and opens it', (
    tester,
  ) async {
    // Token request succeeds, question request says "no results": start()
    // finishes quickly without real network and without pending timers.
    final client = MockClient((request) async {
      if (request.url.path.contains('api_token')) {
        return http.Response(
          jsonEncode({'response_code': 0, 'token': 'T'}),
          200,
        );
      }
      return http.Response(
        jsonEncode({'response_code': 1, 'results': []}),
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

    await tester.tap(find.text('General Knowledge'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Quiz'), findsOneWidget);
  });
}
