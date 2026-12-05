import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the best score per category + difficulty (and overall) offline.
class BestScoresStore {
  BestScoresStore(this._prefs);

  static const _overallKey = 'best_overall';
  final SharedPreferences _prefs;

  String _key(int categoryId, Difficulty d) => 'best_${categoryId}_${d.name}';

  /// Best score for this category and difficulty, or 0 if never played.
  int bestFor(int categoryId, Difficulty d) =>
      _prefs.getInt(_key(categoryId, d)) ?? 0;

  /// Best score across everything, or 0 if never played.
  int get overallBest => _prefs.getInt(_overallKey) ?? 0;

  /// Saves [score]; returns true only if it strictly beat the stored best.
  Future<bool> saveIfBest(int categoryId, Difficulty d, int score) async {
    // Overall is updated independently: it is always max(old, score).
    if (score > overallBest) {
      await _prefs.setInt(_overallKey, score);
    }
    if (score <= bestFor(categoryId, d)) return false;
    await _prefs.setInt(_key(categoryId, d), score);
    return true;
  }
}
