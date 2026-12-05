import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/errors/failure.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/auth/domain/user_profile.dart';
import 'package:quiz_rush/features/auth/presentation/auth_providers.dart';

void main() {
  late ProviderContainer c;

  setUp(() {
    c = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(InMemoryAuthRepository()),
      ],
    );
    c.listen(authStateProvider, (_, _) {});
    c.listen(authControllerProvider, (_, _) {});
  });

  test(
    'signInAnonymously → AsyncData and authStateProvider emits the user',
    () async {
      expect(await c.read(authStateProvider.future), isNull);

      await c.read(authControllerProvider.notifier).signInAnonymously();
      expect(c.read(authControllerProvider), isA<AsyncData<void>>());

      await Future<void>.delayed(Duration.zero); // let the stream deliver
      expect(c.read(authStateProvider).value?.uid, 'user-1');
    },
  );

  test('wrong password → AsyncError(UserFacingException)', () async {
    await c.read(authControllerProvider.notifier).signInWithEmail('a@b.c', 'x');
    final state = c.read(authControllerProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<UserFacingException>());
    expect(
      (state.error! as UserFacingException).message,
      'Wrong email or password.',
    );
  });

  test('register then signOut', () async {
    final controller = c.read(authControllerProvider.notifier);
    await controller.register('a@b.c', 'secret1', 'Ann');
    expect(c.read(authControllerProvider).hasError, isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authStateProvider).value?.displayName, 'Ann');

    await controller.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authStateProvider).value, isNull);
  });

  test('an action that throws ends in AsyncError, not loading', () async {
    final throwing = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [authRepositoryProvider.overrideWithValue(_ThrowingAuth())],
    );
    throwing.listen(authControllerProvider, (_, _) {});

    await throwing.read(authControllerProvider.notifier).signInAnonymously();
    final state = throwing.read(authControllerProvider);
    expect(state.isLoading, isFalse);
    expect(
      (state.error! as UserFacingException).message,
      'Sign-in failed. Please try again.',
    );
  });
}

/// Auth whose anonymous sign-in throws instead of returning an Err.
class _ThrowingAuth extends InMemoryAuthRepository {
  @override
  Future<Result<UserProfile>> signInAnonymously() =>
      throw StateError('plugin crashed');
}
