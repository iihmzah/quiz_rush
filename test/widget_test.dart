import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/app/app.dart';

import 'helpers/test_app.dart';

// Smoke test only; Task 12 replaces it with real app tests.
void main() {
  testWidgets('QuizRushApp starts on the login screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: await baseOverrides(),
        child: const QuizRushApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Play as guest'), findsOneWidget);
  });
}
