import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/scoreboard/data/in_memory_scoreboard_repository.dart';
import 'package:quiz_rush/features/scoreboard/domain/score_entry.dart';

ScoreEntry entry(int score, {int categoryId = 9, String? id}) => ScoreEntry(
  id: id ?? 'id$score',
  uid: 'u',
  displayName: 'Ann',
  score: score,
  accuracy: 0.5,
  bestStreak: 1,
  categoryId: categoryId,
  categoryName: 'Cat $categoryId',
  difficulty: Difficulty.easy,
  createdAt: DateTime.utc(2026),
);

List<ScoreEntry> unwrap(Result<List<ScoreEntry>> r) =>
    (r as Ok<List<ScoreEntry>>).value;

void main() {
  test('returns at most 20 entries, highest first', () async {
    final repo = InMemoryScoreboardRepository();
    for (var i = 1; i <= 25; i++) {
      await repo.submit(entry(i));
    }
    final list = unwrap(await repo.topScores().first);
    expect(list.length, 20);
    expect(list.first.score, 25);
    expect(list.last.score, 6);
  });

  test('category filter works', () async {
    final repo = InMemoryScoreboardRepository();
    await repo.submit(entry(50, categoryId: 9));
    await repo.submit(entry(70, categoryId: 11));
    final list = unwrap(await repo.topScores(categoryId: 11).first);
    expect(list.map((e) => e.score), [70]);
  });

  test('stream emits current list first and again after submit', () async {
    final repo = InMemoryScoreboardRepository();
    await repo.submit(entry(10));
    final emissions = <List<ScoreEntry>>[];
    final sub = repo.topScores().listen((r) => emissions.add(unwrap(r)));
    await Future<void>.delayed(Duration.zero);
    expect(emissions.length, 1);
    await repo.submit(entry(20));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(emissions.length, 2);
    expect(emissions.last.map((e) => e.score), [20, 10]);
  });
}
