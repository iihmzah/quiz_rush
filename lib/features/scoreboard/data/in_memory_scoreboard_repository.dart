import 'dart:async';

import '../../../app/constants.dart';
import '../../../core/errors/result.dart';
import '../domain/score_entry.dart';
import 'scoreboard_repository.dart';

/// Scoreboard kept in memory; behaves like the Firestore one.
class InMemoryScoreboardRepository implements ScoreboardRepository {
  final List<ScoreEntry> _entries = [];
  final StreamController<void> _changed = StreamController.broadcast();

  @override
  Future<Result<void>> submit(ScoreEntry entry) async {
    _entries.add(entry);
    _changed.add(null);
    return const Ok(null);
  }

  Result<List<ScoreEntry>> _top(int? categoryId) {
    final list =
        _entries
            .where((e) => categoryId == null || e.categoryId == categoryId)
            .toList()
          ..sort((a, b) => b.score.compareTo(a.score));
    return Ok(list.take(scoreboardLimit).toList());
  }

  // Stream.multi: each listener gets the current list first, then updates.
  @override
  Stream<Result<List<ScoreEntry>>> topScores({int? categoryId}) => Stream.multi(
    (listener) {
      listener.add(_top(categoryId));
      final sub = _changed.stream.listen((_) => listener.add(_top(categoryId)));
      listener.onCancel = sub.cancel;
    },
  );
}
