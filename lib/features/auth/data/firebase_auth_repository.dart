import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/errors/result.dart';
import '../domain/user_profile.dart';
import 'auth_error_messages.dart';
import 'auth_repository.dart';

/// Real Firebase Auth. Not unit-tested (needs a backend); needs
/// `flutterfire configure` + `Firebase.initializeApp` before use.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  UserProfile? _toProfile(User? user) {
    if (user == null) return null;
    final email = user.email;
    final fallbackName = user.isAnonymous
        ? UserProfile.guestName(user.uid)
        : (email != null ? email.split('@').first : 'Player');
    return UserProfile(
      uid: user.uid,
      displayName: user.displayName ?? fallbackName,
      email: email,
      isAnonymous: user.isAnonymous,
    );
  }

  // userChanges (not Firebase's authStateChanges) also fires when the
  // profile changes, so Home shows the display name set right after sign-up.
  @override
  Stream<UserProfile?> authStateChanges() =>
      _auth.userChanges().map(_toProfile);

  @override
  UserProfile? get currentUser => _toProfile(_auth.currentUser);

  /// Runs [action] and maps Firebase errors to user-facing messages.
  Future<Result<UserProfile>> _guard(Future<User?> Function() action) async {
    try {
      final user = _toProfile(await action());
      return user == null ? Err(authErrorMessage('')) : Ok(user);
    } on FirebaseException catch (e) {
      return Err(authErrorMessage(e.code));
    }
  }

  @override
  Future<Result<UserProfile>> signInAnonymously() =>
      _guard(() async => (await _auth.signInAnonymously()).user);

  @override
  Future<Result<UserProfile>> signInWithEmail(String email, String password) =>
      _guard(
        () async => (await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        )).user,
      );

  @override
  Future<Result<UserProfile>> registerWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    final User user;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final created = credential.user;
      if (created == null) return Err(authErrorMessage(''));
      user = created;
    } on FirebaseException catch (e) {
      return Err(authErrorMessage(e.code));
    }

    // The account exists and the user is signed in now, so the profile steps
    // are best-effort: a failure here must not be reported as a failed sign-up.
    try {
      await user.updateDisplayName(displayName);
      await _firestore.collection('users').doc(user.uid).set({
        'displayName': displayName,
        'email': email,
        'createdAt': Timestamp.now(),
      });
    } on FirebaseException {
      // Ignored on purpose; see comment above.
    }
    return Ok(
      UserProfile(
        uid: user.uid,
        displayName: displayName,
        email: user.email ?? email,
        isAnonymous: false,
      ),
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
