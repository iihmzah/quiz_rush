import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/auth/domain/user_profile.dart';

void main() {
  test('anonymous sign-in gives a guest profile and emits it', () async {
    final repo = InMemoryAuthRepository();
    expect(repo.currentUser, isNull);
    final result = await repo.signInAnonymously();
    final user = (result as Ok).value;
    expect(user.isAnonymous, isTrue);
    expect(user.displayName, startsWith('Player-'));
    expect(user.displayName.length, 'Player-'.length + 4);
    expect(repo.currentUser, user);
    expect(await repo.authStateChanges().first, user);
  });

  test(
    'new listeners get the current user first (null when signed out)',
    () async {
      final repo = InMemoryAuthRepository();
      expect(await repo.authStateChanges().first, isNull);
    },
  );

  test('register then sign in works', () async {
    final repo = InMemoryAuthRepository();
    final reg = (await repo.registerWithEmail(
      'a@b.com',
      'secret1',
      'Ann',
    )) as Ok<UserProfile>;
    expect(reg.value.displayName, 'Ann');
    expect(reg.value.email, 'a@b.com');
    expect(reg.value.isAnonymous, isFalse);
    await repo.signOut();
    final login =
        (await repo.signInWithEmail('a@b.com', 'secret1')) as Ok<UserProfile>;
    expect(login.value.uid, reg.value.uid);
    expect(repo.currentUser, reg.value);
  });

  test('wrong password and unknown email give the same message', () async {
    final repo = InMemoryAuthRepository();
    await repo.registerWithEmail('a@b.com', 'secret1', 'Ann');
    final wrong = await repo.signInWithEmail('a@b.com', 'nope');
    expect((wrong as Err).message, 'Wrong email or password.');
    final unknown = await repo.signInWithEmail('x@b.com', 'secret1');
    expect((unknown as Err).message, 'Wrong email or password.');
  });

  test('duplicate email is rejected', () async {
    final repo = InMemoryAuthRepository();
    await repo.registerWithEmail('a@b.com', 'secret1', 'Ann');
    final again = await repo.registerWithEmail('a@b.com', 'secret1', 'Ann2');
    expect(
      (again as Err).message,
      'An account with this email already exists.',
    );
  });

  test('weak password is rejected', () async {
    final repo = InMemoryAuthRepository();
    final r = await repo.registerWithEmail('a@b.com', '123', 'Ann');
    expect((r as Err).message, 'Password must be at least 6 characters.');
  });

  test('signOut emits null', () async {
    final repo = InMemoryAuthRepository();
    await repo.signInAnonymously();
    final emitted = <Object?>[];
    final sub = repo.authStateChanges().listen(emitted.add);
    await Future<void>.delayed(Duration.zero);
    await repo.signOut();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(emitted.length, 2);
    expect(emitted.last, isNull);
    expect(repo.currentUser, isNull);
  });
}
