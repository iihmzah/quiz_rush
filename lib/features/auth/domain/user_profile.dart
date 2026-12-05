/// The signed-in player. Guests (anonymous users) have no email.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    this.email,
    required this.isAnonymous,
  });

  final String uid;
  final String displayName;
  final String? email;
  final bool isAnonymous;

  /// Friendly name for guests, e.g. `Player-ABCD` from uid `abcd1234`.
  static String guestName(String uid) =>
      'Player-${uid.substring(0, 4).toUpperCase()}';
}
