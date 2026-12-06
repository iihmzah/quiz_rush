import 'package:material_ui/material_ui.dart';

import '../../app/constants.dart';
import '../../app/theme.dart';

/// Small pill showing the score (and a flame when on a streak).
/// The Hero lets it fly into the same chip on the Results screen.
class ScoreChip extends StatelessWidget {
  const ScoreChip({super.key, required this.score, this.streak = 0});

  final int score;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onFire = streak >= streakThreshold;
    return Hero(
      tag: 'score-chip',
      child: Semantics(
        // Screen readers get the streak too (the flame emoji is excluded).
        label: onFire ? 'Score $score, streak $streak' : 'Score $score',
        excludeSemantics: true,
        child: Material(
          color: onFire ? scheme.streak : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              onFire ? '🔥 $streak  Score $score' : 'Score $score',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: onFire ? onStatusColor : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
