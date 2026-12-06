import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/score_chip.dart';
import '../../quiz/domain/quiz_round.dart';
import '../../quiz/presentation/quiz_controller.dart';
import '../../quiz/presentation/quiz_state.dart';
import 'results_controller.dart';
import 'widgets/confetti.dart';

/// Accuracy from which the round is celebrated with confetti.
const _confettiAccuracy = 0.7;

/// End of a round: score (counting up), accuracy, best streak and what next.
/// Saving was started by the Quiz screen; here we only show its status.
class ResultsScreen extends ConsumerStatefulWidget {
  const ResultsScreen({super.key});

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen> {
  // Read ONCE: "Play again" puts the quiz back into loading, and this
  // screen must keep showing the finished round while it slides away.
  late final QuizRound? _round = switch (ref.read(quizControllerProvider)) {
    QuizFinished(:final round) => round,
    _ => null,
  };

  void _playAgain() {
    final round = _round!;
    // Not awaited: the Quiz screen shows loading / error itself.
    unawaited(
      ref
          .read(quizControllerProvider.notifier)
          .start(round.category, round.difficulty),
    );
    Navigator.pushReplacementNamed(context, Routes.quiz);
  }

  // Home is the first route (AuthGate), so drop everything above it.
  void _goHome() => Navigator.popUntil(context, (route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final round = _round;
    final status = ref.watch(resultsControllerProvider);
    final calm = MediaQuery.disableAnimationsOf(context);
    final isNewBest = status is Saved && status.isNewBest;
    final celebrate =
        round != null &&
        !calm &&
        (isNewBest || round.accuracy >= _confettiAccuracy);

    return PopScope(
      // The round is over: back goes Home, never to Categories.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Results')),
        body: Stack(
          children: [
            SafeArea(
              child: round == null
                  // Should not happen (Results is only opened after a
                  // finished round), but never crash: offer the way home.
                  ? Center(
                      child: FilledButton(
                        onPressed: _goHome,
                        child: const Text('Home'),
                      ),
                    )
                  : _ResultsBody(
                      round: round,
                      status: status,
                      calm: calm,
                      onPlayAgain: _playAgain,
                      onHome: _goHome,
                    ),
            ),
            // Last child so it falls over everything; the condition only
            // turns true once, so the confetti starts once.
            if (celebrate) const Positioned.fill(child: Confetti()),
          ],
        ),
      ),
    );
  }
}

class _ResultsBody extends StatelessWidget {
  const _ResultsBody({
    required this.round,
    required this.status,
    required this.calm,
    required this.onPlayAgain,
    required this.onHome,
  });

  final QuizRound round;
  final SaveStatus status;
  final bool calm;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = this.status;
    final percent = (round.accuracy * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Same Hero tag as the chip on the Quiz screen: it flies here.
          Center(child: ScoreChip(score: round.score)),
          const SizedBox(height: 16),
          if (status is Saved && status.isNewBest)
            Center(
              child: Chip(
                avatar: const Icon(Icons.emoji_events, color: onStatusColor),
                label: const Text(
                  'New best!',
                  style: TextStyle(color: onStatusColor),
                ),
                backgroundColor: scheme.streak,
              ),
            ),
          const SizedBox(height: 8),
          // Counts from 0 to the score; reduced motion shows it at once.
          Semantics(
            label: '${round.score} points',
            excludeSemantics: true, // don't read every in-between number
            child: TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: round.score),
              duration: calm
                  ? Duration.zero
                  : const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => Text(
                '$value',
                textAlign: TextAlign.center,
                style: textTheme.displayLarge,
              ),
            ),
          ),
          const Text('points', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _StatCard(label: 'Accuracy', value: '$percent%'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Best streak',
                  value: '${round.bestStreak}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (status is Saving)
            const Text('Saving your score…', textAlign: TextAlign.center),
          if (status is Saved && status.warning != null)
            Row(
              children: [
                Icon(Icons.warning_amber, color: scheme.error),
                const SizedBox(width: 8),
                Expanded(child: Text(status.warning!)),
              ],
            ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onPlayAgain, child: const Text('Play again')),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, Routes.scoreboard),
            child: const Text('Scoreboard'),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onHome, child: const Text('Home')),
        ],
      ),
    );
  }
}

/// Small card with a caption and a big number.
class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(label),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}
