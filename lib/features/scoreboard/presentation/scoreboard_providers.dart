import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../domain/score_entry.dart';

/// Category filter for the scoreboard; `null` means all categories.
class ScoreboardFilter extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? categoryId) => state = categoryId;
}

final scoreboardFilterProvider = NotifierProvider<ScoreboardFilter, int?>(
  ScoreboardFilter.new,
);

/// Live top scores for the current filter. Because it `watch`es the filter,
/// changing the filter rebuilds it with a new query.
final topScoresProvider = StreamProvider<List<ScoreEntry>>((ref) {
  final categoryId = ref.watch(scoreboardFilterProvider);
  return ref
      .watch(scoreboardRepositoryProvider)
      .topScores(categoryId: categoryId)
      .map(
        (result) => switch (result) {
          Ok(:final value) => value,
          Err(:final message) => throw UserFacingException(message),
        },
      );
});
