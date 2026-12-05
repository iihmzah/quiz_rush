import '../../../core/errors/result.dart';
import '../domain/score_entry.dart';

/// Shown when the online scoreboard can't be reached (the local best is kept).
const scoreboardErrorMessage =
    "Couldn't reach the scoreboard. Your score is saved on this phone.";

/// Saves and reads leaderboard entries.
abstract interface class ScoreboardRepository {
  Future<Result<void>> submit(ScoreEntry entry);

  /// Top `scoreboardLimit` entries, highest score first. Emits again whenever
  /// the data changes. [categoryId] null means all categories.
  Stream<Result<List<ScoreEntry>>> topScores({int? categoryId});
}
