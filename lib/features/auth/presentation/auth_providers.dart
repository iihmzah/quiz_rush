import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../data/auth_error_messages.dart';
import '../domain/user_profile.dart';

/// The signed-in user, or null. Updates on every sign-in / sign-out.
final authStateProvider = StreamProvider<UserProfile?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Sign-in actions for the login screen. State is loading while a call runs
/// and `AsyncError(UserFacingException)` when it fails.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signInAnonymously() =>
      _run(() => ref.read(authRepositoryProvider).signInAnonymously());

  Future<void> signInWithEmail(String email, String password) => _run(
    () => ref.read(authRepositoryProvider).signInWithEmail(email, password),
  );

  Future<void> register(String email, String password, String name) => _run(
    () => ref
        .read(authRepositoryProvider)
        .registerWithEmail(email, password, name),
  );

  Future<void> signOut() => _run(() async {
    await ref.read(authRepositoryProvider).signOut();
    return const Ok(null);
  });

  // Shared loading → data/error handling for every action.
  Future<void> _run(Future<Result<Object?>> Function() action) async {
    state = const AsyncLoading();
    Result<Object?> result;
    try {
      result = await action();
    } catch (_) {
      // An exception the repository didn't map must not leave us loading.
      result = Err(authErrorMessage(''));
    }
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => const AsyncData(null),
      Err(:final message) => AsyncError(
        UserFacingException(message),
        StackTrace.current,
      ),
    };
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
