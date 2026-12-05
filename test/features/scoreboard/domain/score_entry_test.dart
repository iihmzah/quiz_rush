import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/scoreboard/domain/score_entry.dart';

void main() {
  final entry = ScoreEntry(
    id: 's1',
    uid: 'u1',
    displayName: 'Ann',
    score: 123,
    accuracy: 0.8,
    bestStreak: 4,
    categoryId: 9,
    categoryName: 'General Knowledge',
    difficulty: Difficulty.hard,
    createdAt: DateTime.utc(2026, 1, 2, 3, 4),
  );

  test('toMap omits id and stores difficulty by name', () {
    final map = entry.toMap();
    expect(map.containsKey('id'), isFalse);
    expect(map['difficulty'], 'hard');
    expect(map['createdAt'], DateTime.utc(2026, 1, 2, 3, 4));
  });

  test('fromMap(toMap) round-trips', () {
    final copy = ScoreEntry.fromMap('s1', entry.toMap());
    expect(copy.id, 's1');
    expect(copy.uid, 'u1');
    expect(copy.displayName, 'Ann');
    expect(copy.score, 123);
    expect(copy.accuracy, 0.8);
    expect(copy.bestStreak, 4);
    expect(copy.categoryId, 9);
    expect(copy.categoryName, 'General Knowledge');
    expect(copy.difficulty, Difficulty.hard);
    expect(copy.createdAt, entry.createdAt);
  });

  test('fromMap accepts an int accuracy', () {
    final map = entry.toMap()..['accuracy'] = 1;
    expect(ScoreEntry.fromMap('s1', map).accuracy, 1.0);
  });
}
