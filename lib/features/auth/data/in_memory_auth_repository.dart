import 'dart:async';

import '../../../core/errors/result.dart';
import '../domain/user_profile.dart';
import 'auth_error_messages.dart';
import 'auth_repository.dart';

/// Fake auth that keeps everything in memory. Behaves like Firebase Auth
/// (same error messages) so tests and the app work before Firebase is set up.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({String Function()? uidGenerator})
    : _newUid = uidGenerator ?? _counterUid();

  final String Function() _newUid;
  final Map<String, _Account> _accounts = {};
  final StreamController<UserProfile?> _changes = StreamController.broadcast();
  UserProfile? _current;

  static String Function() _counterUid() {
    var n = 0;
    return () => 'user-${++n}';
  }

  @override
  UserProfile? get currentUser => _current;

  // Stream.multi gives every listener the current user first, then updates.
  @override
  Stream<UserProfile?> authStateChanges() => Stream.multi((listener) {
    listener.add(_current);
    final sub = _changes.stream.listen(listener.add);
    listener.onCancel = sub.cancel;
  });

  void _setCurrent(UserProfile? user) {
    _current = user;
    _changes.add(user);
  }

  @override
  Future<Result<UserProfile>> signInAnonymously() async {
    final uid = _newUid();
    final user = UserProfile(
      uid: uid,
      displayName: UserProfile.guestName(uid),
      isAnonymous: true,
    );
    _setCurrent(user);
    return Ok(user);
  }

  @override
  Future<Result<UserProfile>> signInWithEmail(
    String email,
    String password,
  ) async {
    final account = _accounts[email];
    // Same message for unknown email and wrong password, like Firebase.
    if (account == null || account.password != password) {
      return Err(authErrorMessage('wrong-password'));
    }
    _setCurrent(account.profile);
    return Ok(account.profile);
  }

  @override
  Future<Result<UserProfile>> registerWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    if (_accounts.containsKey(email)) {
      return Err(authErrorMessage('email-already-in-use'));
    }
    if (password.length < 6) return Err(authErrorMessage('weak-password'));
    final profile = UserProfile(
      uid: _newUid(),
      displayName: displayName,
      email: email,
      isAnonymous: false,
    );
    _accounts[email] = _Account(password, profile);
    _setCurrent(profile);
    return Ok(profile);
  }

  @override
  Future<void> signOut() async => _setCurrent(null);
}

class _Account {
  const _Account(this.password, this.profile);
  final String password;
  final UserProfile profile;
}
