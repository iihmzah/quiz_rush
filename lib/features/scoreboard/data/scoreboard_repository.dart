import '../../../core/errors/result.dart';
import '../domain/score_entry.dart';

/// Saves and reads leaderboard entries.
abstract interface class ScoreboardRepository {
  Future<Result<void>> submit(ScoreEntry entry);

  /// Top `scoreboardLimit` entries, highest score first. Emits again whenever
  /// the data changes. [categoryId] null means all categories.
  Stream<Result<List<ScoreEntry>>> topScores({int? categoryId});
}
