import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/app/app.dart';

void main() {
  testWidgets('QuizRushApp builds inside a ProviderScope', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: QuizRushApp()));

    expect(find.text('QuizRush'), findsOneWidget);
  });
}
