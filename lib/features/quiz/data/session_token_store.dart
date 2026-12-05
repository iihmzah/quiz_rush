import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the Open Trivia DB session token so questions don't repeat.
class SessionTokenStore {
  SessionTokenStore(this._prefs);

  static const _key = 'opentdb_token';
  final SharedPreferences _prefs;

  String? read() => _prefs.getString(_key);
  Future<void> save(String token) => _prefs.setString(_key, token);
  Future<void> clear() => _prefs.remove(_key);
}
