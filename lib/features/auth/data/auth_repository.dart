import '../../../core/errors/result.dart';
import '../domain/user_profile.dart';

/// Sign-in operations. The app talks to this interface only, so tests and
/// the not-yet-configured app can use the in-memory version.
abstract interface class AuthRepository {
  /// Emits the current user (or null) to each new listener, then every change.
  Stream<UserProfile?> authStateChanges();

  UserProfile? get currentUser;

  Future<Result<UserProfile>> signInAnonymously();

  Future<Result<UserProfile>> signInWithEmail(String email, String password);

  Future<Result<UserProfile>> registerWithEmail(
    String email,
    String password,
    String displayName,
  );

  Future<void> signOut();
}
