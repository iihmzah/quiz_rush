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

  @override
  Stream<UserProfile?> authStateChanges() =>
      _auth.authStateChanges().map(_toProfile);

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
  ) => _guard(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) return null;
    await user.updateDisplayName(displayName);
    await _firestore.collection('users').doc(user.uid).set({
      'displayName': displayName,
      'email': email,
      'createdAt': Timestamp.now(),
    });
    // Reload so the updated displayName is visible on currentUser.
    await user.reload();
    return _auth.currentUser;
  });

  @override
  Future<void> signOut() => _auth.signOut();
}
