import '../../quiz/domain/difficulty.dart';

/// One finished round on the scoreboard (Firestore `scores` document).
class ScoreEntry {
  const ScoreEntry({
    required this.id,
    required this.uid,
    required this.displayName,
    required this.score,
    required this.accuracy,
    required this.bestStreak,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final String displayName;
  final int score;
  final double accuracy;
  final int bestStreak;
  final int categoryId;
  final String categoryName;
  final Difficulty difficulty;
  final DateTime createdAt;

  /// Map without `id` (the id is the document id). `createdAt` stays a
  /// DateTime here; the Firestore repository converts it to a Timestamp.
  Map<String, Object?> toMap() => {
    'uid': uid,
    'displayName': displayName,
    'score': score,
    'accuracy': accuracy,
    'bestStreak': bestStreak,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'difficulty': difficulty.name,
    'createdAt': createdAt,
  };

  factory ScoreEntry.fromMap(String id, Map<String, Object?> map) => ScoreEntry(
    id: id,
    uid: map['uid'] as String,
    displayName: map['displayName'] as String,
    score: map['score'] as int,
    // Firestore may hand back an int for a whole number like 1.0.
    accuracy: (map['accuracy'] as num).toDouble(),
    bestStreak: map['bestStreak'] as int,
    categoryId: map['categoryId'] as int,
    categoryName: map['categoryName'] as String,
    difficulty: Difficulty.values.byName(map['difficulty'] as String),
    createdAt: map['createdAt'] as DateTime,
  );
}
