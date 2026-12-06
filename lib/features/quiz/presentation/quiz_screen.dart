import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/constants.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../../../core/widgets/score_chip.dart';
import '../../../core/widgets/timer_ring.dart';
import '../../results/presentation/results_controller.dart';
import 'quiz_controller.dart';
import 'quiz_state.dart';
import 'widgets/question_card.dart';

/// The round itself: timer ring, progress bar, question and answers.
/// All game rules live in [QuizController]; this screen only shows its state.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizControllerProvider);

    // Runs once per state change (not per build): when the round has just
    // finished, save it ONCE and replace this screen with Results.
    ref.listen(quizControllerProvider, (previous, next) {
      if (next is QuizFinished && previous is! QuizFinished) {
        unawaited(
          ref.read(resultsControllerProvider.notifier).save(next.round),
        );
        // The last question can time out while "Quit this round?" is open.
        // Close the dialog first, else Results would replace the dialog.
        if (ModalRoute.of(context)?.isCurrent == false) Navigator.pop(context);
        Navigator.pushReplacementNamed(context, Routes.results);
      }
    });

    return PopScope(
      // Back never leaves directly: a running round asks first (see below).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack(context, ref);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            state is QuizInProgress
                ? '${state.round.currentIndex + 1} / ${state.round.questions.length}'
                : 'Quiz',
            semanticsLabel: state is QuizInProgress
                ? 'Question ${state.round.currentIndex + 1} of '
                      '${state.round.questions.length}'
                : null,
          ),
          actions: [
            if (state is QuizInProgress)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: ScoreChip(
                    score: state.round.score,
                    streak: state.round.streak,
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: switch (state) {
            QuizInProgress() => _RoundView(state: state),
            QuizError(:final message) => ErrorRetryView(
              message: message,
              onRetry: ref.read(quizControllerProvider.notifier).retry,
            ),
            // Shown for a moment while Results slides in; it holds the
            // score chip so the Hero can fly from here to Results.
            QuizFinished(:final round) => Center(
              child: ScoreChip(score: round.score, streak: round.streak),
            ),
            // QuizIdle only appears for a frame after quit() while the
            // screen closes (or if opened without start()): show loading.
            QuizLoading() || QuizIdle() => const _LoadingView(),
          },
        ),
      ),
    );
  }

  Future<void> _onBack(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(quizControllerProvider.notifier);
    if (ref.read(quizControllerProvider) is! QuizInProgress) {
      // Loading or error: nothing to lose, leave straight away.
      controller.quit();
      Navigator.pop(context);
      return;
    }
    // The clock keeps running while the dialog is open, otherwise the
    // dialog would be a free "pause to think" button.
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit this round?'),
        content: const Text('Your score for this round will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (quit != true || !context.mounted) return;
    // quizControllerProvider lives as long as the app, so its timers must
    // be stopped by hand before leaving.
    controller.quit();
    Navigator.pop(context);
  }
}

/// Spinner + text while the questions download.
class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            const Text('Getting questions…'),
            const SizedBox(height: 8),
            // Up to 3 requests (token, reset, questions) 5 s apart: say why
            // the wait can be long so it does not look frozen.
            Text(
              'The quiz server allows one request every 5 seconds, '
              'so this can take up to 15 seconds.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Timer ring, progress bar, sliding question card and the feedback line.
class _RoundView extends ConsumerWidget {
  const _RoundView({required this.state});

  final QuizInProgress state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final round = state.round;
    final feedback = state.feedback;
    final total = round.questions.length;
    // Reduced motion: no slide, the bar jumps; colours and the 1 s reveal stay.
    final calm = MediaQuery.disableAnimationsOf(context);
    // A question counts as done as soon as it is answered (reveal included).
    final done = round.currentIndex + (feedback == null ? 0 : 1);
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: TimerRing(
              secondsLeft: state.secondsLeft,
              totalSeconds: secondsPerQuestion,
              questionIndex: round.currentIndex,
              running: feedback == null, // the ring freezes during the reveal
            ),
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween(end: done / total),
            duration: calm ? Duration.zero : const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 8,
                color: scheme.primary,
                semanticsLabel: 'Questions done',
              ),
            ),
          ),
          const SizedBox(height: 16),
          ClipRect(
            child: AnimatedSwitcher(
              duration: calm
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              // Keep the card at the top while old and new overlap.
              // `?current` adds the new card only if it is not null.
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              transitionBuilder: (child, animation) {
                // The new question comes in from the right; the old one runs
                // the same animation in reverse, so it leaves to the left.
                final incoming = child.key == ValueKey(round.currentIndex);
                final offset = Tween(
                  begin: Offset(incoming ? 1 : -1, 0),
                  end: Offset.zero,
                ).animate(animation);
                return SlideTransition(
                  position: offset,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              // A new key per question tells the switcher to animate; feedback
              // changes keep the key, so the buttons just recolour (and shake).
              child: QuestionCard(
                key: ValueKey(round.currentIndex),
                question: round.currentQuestion,
                feedback: feedback,
                onAnswer: ref.read(quizControllerProvider.notifier).answer,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // liveRegion: screen readers announce the result without a tap.
          Semantics(
            liveRegion: true,
            child: SizedBox(
              height: 48,
              child: Center(
                child: feedback == null
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Icon + words, so the result never relies on
                          // colour alone (green text would also be too pale).
                          Icon(
                            feedback.isCorrect
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: feedback.isCorrect
                                ? scheme.correct
                                : scheme.wrong,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              feedbackMessage(feedback, streak: round.streak),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
