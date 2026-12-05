import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';

import '../../../helpers/test_app.dart';

Future<Widget> _app(InMemoryAuthRepository repo) =>
    testRoutedApp(overrides: [authRepositoryProvider.overrideWithValue(repo)]);

void main() {
  testWidgets('guest button signs in and AuthGate shows Home', (tester) async {
    final repo = InMemoryAuthRepository(uidGenerator: () => 'abcd1234');
    await tester.pumpWidget(await _app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play as guest'));
    await tester.pumpAndSettle();

    expect(find.text('Hi, Player-ABCD'), findsOneWidget);
    expect(repo.currentUser, isNotNull);
  });

  testWidgets('wrong password shows the repository message', (tester) async {
    await tester.pumpWidget(await _app(InMemoryAuthRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('email-field')), 'a@b.co');
    await tester.enterText(find.byKey(const Key('password-field')), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('validation errors show and nothing is submitted', (
    tester,
  ) async {
    await tester.pumpWidget(await _app(InMemoryAuthRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('register mode adds display name and creates the account', (
    tester,
  ) async {
    await tester.pumpWidget(await _app(InMemoryAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('name-field')), findsNothing);
    await tester.tap(find.text('No account yet? Create account'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('name-field')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('name-field')), 'Sam');
    await tester.enterText(find.byKey(const Key('email-field')), 'a@b.co');
    await tester.enterText(find.byKey(const Key('password-field')), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Hi, Sam'), findsOneWidget);
  });
}
