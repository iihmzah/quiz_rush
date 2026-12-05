import '../../../app/constants.dart';

/// Points for one answer: 10 per correct + seconds left as time bonus.
/// [newStreak] is the streak INCLUDING this answer; from [streakThreshold]
/// on, the points are multiplied by [streakMultiplier].
int pointsFor({
  required bool correct,
  required int secondsLeft,
  required int newStreak,
}) {
  if (!correct) return 0;
  final base = 10 + secondsLeft;
  if (newStreak >= streakThreshold) {
    // toInt() truncates (17 * 1.5 = 25.5 -> 25), keeping scores whole.
    return (base * streakMultiplier).toInt();
  }
  return base;
}
