import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';
import 'package:quiz_rush/features/scoreboard/domain/score_entry.dart';
import 'package:quiz_rush/features/scoreboard/presentation/scoreboard_providers.dart';

ScoreEntry _entry(int categoryId, int score) => ScoreEntry(
  id: '',
  uid: 'u$score',
  displayName: 'P$score',
  score: score,
  accuracy: 1,
  bestStreak: 3,
  categoryId: categoryId,
  categoryName: 'Cat $categoryId',
  difficulty: Difficulty.easy,
  createdAt: DateTime(2026),
);

void main() {
  test('filter null shows all; setting a category filters the list', () async {
    final repo = InMemoryScoreboardRepository();
    await repo.submit(_entry(9, 50));
    await repo.submit(_entry(10, 80));
    await repo.submit(_entry(9, 30));

    final c = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [scoreboardRepositoryProvider.overrideWithValue(repo)],
    );
    c.listen(topScoresProvider, (_, _) {});

    expect(c.read(scoreboardFilterProvider), isNull);
    var list = await c.read(topScoresProvider.future);
    expect(list.map((e) => e.score), [80, 50, 30]);

    c.read(scoreboardFilterProvider.notifier).set(9);
    list = await c.read(topScoresProvider.future);
    expect(list.map((e) => e.score), [50, 30]);

    c.read(scoreboardFilterProvider.notifier).set(null);
    list = await c.read(topScoresProvider.future);
    expect(list, hasLength(3));
  });
}
